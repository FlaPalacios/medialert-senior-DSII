import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/format.dart';

/// RF16: una toma no confirmada en este tiempo queda omitida.
const missedAfter = Duration(minutes: 30);

/// RF15: aplazamiento y máximo de aplazamientos.
const snoozeDuration = Duration(minutes: 10);
const maxSnoozes = 3;

/// RF09: medicamento tal como figura en la receta. La app no calcula ni modifica dosis.
class Medication {
  const Medication({
    this.id = '',
    required this.name,
    required this.dose,
    required this.times,
    required this.startDate,
    this.endDate,
    this.prescriber,
    this.stock,
    this.unitsPerDose = 1,
  });

  final String id;
  final String name;
  final String dose; // texto libre de la receta: "1 tableta después de cenar"
  final List<String> times; // "HH:mm", ordenados
  final DateTime startDate; // momento desde el que cuentan las tomas
  final DateTime? endDate; // también marca la suspensión (RF10)
  final String? prescriber;
  final int? stock; // RF11: unidades disponibles
  final int unitsPerDose;

  bool isActiveOn(DateTime now) => endDate == null || endDate!.isAfter(now);

  /// RF11: días que alcanzan las unidades disponibles, o null si no se lleva control.
  int? daysLeft() {
    if (stock == null || times.isEmpty) return null;
    return stock! ~/ (times.length * unitsPerDose);
  }

  factory Medication.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return Medication(
      id: d.id,
      name: m['name'] as String? ?? '',
      dose: m['dose'] as String? ?? '',
      times: List<String>.from(m['times'] as List? ?? const [])..sort(),
      startDate: (m['startDate'] as Timestamp).toDate(),
      endDate: (m['endDate'] as Timestamp?)?.toDate(),
      prescriber: m['prescriber'] as String?,
      stock: (m['stock'] as num?)?.toInt(),
      unitsPerDose: (m['unitsPerDose'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'dose': dose,
        'times': times,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': endDate == null ? null : Timestamp.fromDate(endDate!),
        'prescriber': prescriber,
        'stock': stock,
        'unitsPerDose': unitsPerDose,
      };
}

/// Registro guardado de una toma: confirmada o aplazada. Las pendientes y omitidas se deducen.
class DoseRecord {
  const DoseRecord({
    required this.key,
    required this.medId,
    required this.scheduledAt,
    this.takenAt,
    this.snoozes = 0,
    this.snoozeUntil,
  });

  final String key;
  final String medId;
  final DateTime scheduledAt;
  final DateTime? takenAt;
  final int snoozes;
  final DateTime? snoozeUntil;

  bool get taken => takenAt != null;

  factory DoseRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return DoseRecord(
      key: d.id,
      medId: m['medId'] as String? ?? '',
      scheduledAt: (m['scheduledAt'] as Timestamp).toDate(),
      takenAt: (m['takenAt'] as Timestamp?)?.toDate(),
      snoozes: (m['snoozes'] as num?)?.toInt() ?? 0,
      snoozeUntil: (m['snoozeUntil'] as Timestamp?)?.toDate(),
    );
  }
}

enum DoseStatus { taken, pending, missed }

/// Una toma concreta de un medicamento en un día y hora.
class DoseOccurrence {
  const DoseOccurrence(this.med, this.at, this.record);

  final Medication med;
  final DateTime at;
  final DoseRecord? record;

  String get key => doseKey(med.id, at);

  DoseStatus status(DateTime now) {
    if (record?.taken ?? false) return DoseStatus.taken;
    return now.isAfter(at.add(missedAfter)) ? DoseStatus.missed : DoseStatus.pending;
  }

  /// Momento en que debe sonar la alarma (la hora programada o el fin del aplazamiento).
  DateTime get alarmAt => record?.snoozeUntil ?? at;

  /// La alarma debe mostrarse ahora (RF14).
  bool isDue(DateTime now) => status(now) == DoseStatus.pending && !now.isBefore(alarmAt);

  bool get canSnooze => (record?.snoozes ?? 0) < maxSnoozes;

  /// Confirmada dentro de los 30 minutos (para el historial "a tiempo").
  bool get takenOnTime => record?.takenAt != null && !record!.takenAt!.isAfter(at.add(missedAfter));
}

String doseKey(String medId, DateTime at) =>
    '${medId}_${at.year}${_pad(at.month)}${_pad(at.day)}${_pad(at.hour)}${_pad(at.minute)}';

String _pad(int n) => n.toString().padLeft(2, '0');

/// Todas las tomas de los medicamentos entre [from] y [to], en orden cronológico.
List<DoseOccurrence> dosesBetween(
  List<Medication> meds,
  Map<String, DoseRecord> records,
  DateTime from,
  DateTime to,
) {
  final out = <DoseOccurrence>[];
  for (final med in meds) {
    for (var day = dateOnly(from); !day.isAfter(to); day = DateTime(day.year, day.month, day.day + 1)) {
      for (final t in med.times) {
        final (h, m) = parseHhmm(t);
        final at = DateTime(day.year, day.month, day.day, h, m);
        if (at.isBefore(from) || at.isAfter(to) || at.isBefore(med.startDate)) continue;
        if (med.endDate != null && !at.isBefore(med.endDate!)) continue;
        out.add(DoseOccurrence(med, at, records[doseKey(med.id, at)]));
      }
    }
  }
  out.sort((a, b) => a.at.compareTo(b.at));
  return out;
}
