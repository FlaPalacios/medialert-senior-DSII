import 'package:cloud_firestore/cloud_firestore.dart';

/// RF01/RF04: perfil del adulto mayor. Sin DNI ni diagnósticos (RNF14).
class UserProfile {
  const UserProfile({
    required this.name,
    this.birthYear,
    this.caregiverName,
    this.caregiverPhone,
    this.caregiverAuthorized = false,
    this.consentAt,
  });

  final String name;
  final int? birthYear;
  final String? caregiverName;
  final String? caregiverPhone;

  /// RF24: autorización expresa del adulto mayor para avisar al cuidador.
  final bool caregiverAuthorized;

  /// RF02: fecha de aceptación del consentimiento.
  final DateTime? consentAt;

  String get firstName => name.trim().split(' ').first;

  bool get canNotifyCaregiver => caregiverAuthorized && (caregiverPhone?.trim().isNotEmpty ?? false);

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
        name: m['name'] as String? ?? '',
        birthYear: (m['birthYear'] as num?)?.toInt(),
        caregiverName: m['caregiverName'] as String?,
        caregiverPhone: m['caregiverPhone'] as String?,
        caregiverAuthorized: m['caregiverAuthorized'] as bool? ?? false,
        consentAt: (m['consentAt'] as Timestamp?)?.toDate(),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'birthYear': birthYear,
        'caregiverName': caregiverName,
        'caregiverPhone': caregiverPhone,
        'caregiverAuthorized': caregiverAuthorized,
        if (consentAt != null) 'consentAt': Timestamp.fromDate(consentAt!),
      };
}
