import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../domain/appointment.dart';

class AppointmentsRepository {
  AppointmentsRepository(this.uid);
  final String uid;

  CollectionReference<Map<String, dynamic>> get _col => userDoc(uid).collection('appointments');

  Stream<List<Appointment>> watchAll() =>
      _col.orderBy('dateTime').snapshots().map((s) => s.docs.map(Appointment.fromDoc).toList());

  /// RF05/RF07: crea o modifica. Los recordatorios se reprograman solos al cambiar los datos.
  void save(Appointment a) => fireAndForget(_col.doc(a.id.isEmpty ? null : a.id).set(a.toMap()));

  /// RF07: cancelar elimina la cita y sus recordatorios.
  void delete(String id) => fireAndForget(_col.doc(id).delete());

  /// RF08
  void setAttended(String id, bool attended) => fireAndForget(_col.doc(id).update({'attended': attended}));
}

final appointmentsRepositoryProvider = Provider<AppointmentsRepository?>((ref) {
  final uid = ref.watch(uidProvider);
  return uid == null ? null : AppointmentsRepository(uid);
});

final appointmentsProvider = StreamProvider<List<Appointment>>((ref) {
  final repo = ref.watch(appointmentsRepositoryProvider);
  return repo == null ? Stream.value(const []) : repo.watchAll();
});
