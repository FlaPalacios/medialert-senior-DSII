import 'package:cloud_firestore/cloud_firestore.dart';

/// RF05: cita médica.
class Appointment {
  const Appointment({
    this.id = '',
    required this.reason,
    required this.place,
    required this.dateTime,
    this.professional,
    this.notes,
    this.attended,
  });

  final String id;
  final String reason; // motivo o especialidad
  final String place; // establecimiento de salud
  final DateTime dateTime;
  final String? professional;
  final String? notes;

  /// RF08: null = sin marcar, true = asistió, false = no asistió.
  final bool? attended;

  factory Appointment.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return Appointment(
      id: d.id,
      reason: m['reason'] as String? ?? '',
      place: m['place'] as String? ?? '',
      dateTime: (m['dateTime'] as Timestamp).toDate(),
      professional: m['professional'] as String?,
      notes: m['notes'] as String?,
      attended: m['attended'] as bool?,
    );
  }

  Map<String, dynamic> toMap() => {
        'reason': reason,
        'place': place,
        'dateTime': Timestamp.fromDate(dateTime),
        'professional': professional,
        'notes': notes,
        'attended': attended,
      };

  Appointment copyWith({String? reason, String? place, DateTime? dateTime, String? professional, String? notes}) =>
      Appointment(
        id: id,
        reason: reason ?? this.reason,
        place: place ?? this.place,
        dateTime: dateTime ?? this.dateTime,
        professional: professional ?? this.professional,
        notes: notes ?? this.notes,
        attended: attended,
      );
}
