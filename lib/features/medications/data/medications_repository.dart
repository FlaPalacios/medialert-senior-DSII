import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../domain/medication.dart';

class MedicationsRepository {
  MedicationsRepository(this.uid);
  final String uid;

  CollectionReference<Map<String, dynamic>> get _meds => userDoc(uid).collection('medications');
  CollectionReference<Map<String, dynamic>> get _doses => userDoc(uid).collection('doses');

  Stream<List<Medication>> watchAll() =>
      _meds.orderBy('name').snapshots().map((s) => s.docs.map(Medication.fromDoc).toList());

  Stream<Map<String, DoseRecord>> watchDoses(DateTime since) => _doses
      .where('scheduledAt', isGreaterThanOrEqualTo: Timestamp.fromDate(since))
      .snapshots()
      .map((s) => {for (final d in s.docs) d.id: DoseRecord.fromDoc(d)});

  /// RF09/RF10
  void save(Medication m) => fireAndForget(_meds.doc(m.id.isEmpty ? null : m.id).set(m.toMap()));

  /// RF10: suspender = fecha de fin ahora. El historial pasado se conserva.
  void suspend(String id) => fireAndForget(_meds.doc(id).update({'endDate': Timestamp.now()}));

  void delete(String id) => fireAndForget(_meds.doc(id).delete());

  /// RF15: "Ya la tomé". Descuenta las unidades si se lleva control de existencias (RF11).
  void markTaken(DoseOccurrence d) {
    fireAndForget(_doses.doc(d.key).set({
      'medId': d.med.id,
      'scheduledAt': Timestamp.fromDate(d.at),
      'takenAt': Timestamp.now(),
    }, SetOptions(merge: true)));
    if (d.med.stock != null) {
      fireAndForget(_meds.doc(d.med.id).update({'stock': FieldValue.increment(-d.med.unitsPerDose)}));
    }
  }

  /// RF15: "Recordar en 10 minutos".
  void snooze(DoseOccurrence d, DateTime until) => fireAndForget(_doses.doc(d.key).set({
        'medId': d.med.id,
        'scheduledAt': Timestamp.fromDate(d.at),
        'snoozes': (d.record?.snoozes ?? 0) + 1,
        'snoozeUntil': Timestamp.fromDate(until),
      }, SetOptions(merge: true)));
}

final medicationsRepositoryProvider = Provider<MedicationsRepository?>((ref) {
  final uid = ref.watch(uidProvider);
  return uid == null ? null : MedicationsRepository(uid);
});

final medicationsProvider = StreamProvider<List<Medication>>((ref) {
  final repo = ref.watch(medicationsRepositoryProvider);
  return repo == null ? Stream.value(const []) : repo.watchAll();
});

/// Registros de tomas de las últimas 5 semanas (historial y alarmas).
final doseRecordsProvider = StreamProvider<Map<String, DoseRecord>>((ref) {
  final repo = ref.watch(medicationsRepositoryProvider);
  if (repo == null) return Stream.value(const {});
  return repo.watchDoses(dateOnly(DateTime.now()).subtract(const Duration(days: 35)));
});

/// Tomas entre dos fechas, ya cruzadas con sus registros.
List<DoseOccurrence> dosesFor(Ref ref, DateTime from, DateTime to) => dosesBetween(
      ref.watch(medicationsProvider).value ?? const [],
      ref.watch(doseRecordsProvider).value ?? const {},
      from,
      to,
    );

/// RF18: tomas de hoy.
final todayDosesProvider = Provider<List<DoseOccurrence>>((ref) {
  final now = readNow(ref);
  final day = dateOnly(now);
  return dosesFor(ref, day, day.add(const Duration(hours: 23, minutes: 59)));
});

/// Próxima toma pendiente (hoy o mañana).
final nextDoseProvider = Provider<DoseOccurrence?>((ref) {
  final now = readNow(ref);
  final doses = dosesFor(ref, now.subtract(missedAfter), dateOnly(now).add(const Duration(days: 2)));
  for (final d in doses) {
    if (d.status(now) == DoseStatus.pending) return d;
  }
  return null;
});

/// RF14: toma cuya alarma debe estar en pantalla ahora.
final dueDoseProvider = Provider<DoseOccurrence?>((ref) {
  final now = readNow(ref);
  for (final d in dosesFor(ref, now.subtract(missedAfter), now)) {
    if (d.isDue(now)) return d;
  }
  return null;
});
