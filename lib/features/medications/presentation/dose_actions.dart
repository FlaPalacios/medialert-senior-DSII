import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/alarm_service.dart';
import '../data/medications_repository.dart';
import '../domain/medication.dart';

/// RF15: registra la toma y apaga su alarma.
void takeDose(WidgetRef ref, DoseOccurrence d) {
  ref.read(medicationsRepositoryProvider)!.markTaken(d);
  AlarmService.onTaken(d);
}

/// RF15: recordar en 10 minutos (máximo tres veces).
void snoozeDose(WidgetRef ref, DoseOccurrence d) {
  final until = DateTime.now().add(snoozeDuration);
  ref.read(medicationsRepositoryProvider)!.snooze(d, until);
  AlarmService.onSnoozed(d, until);
}
