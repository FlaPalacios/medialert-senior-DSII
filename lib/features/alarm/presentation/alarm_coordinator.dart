import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/alarm_service.dart';
import '../../../core/settings.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../auth/data/auth_repository.dart';
import '../../medications/data/medications_repository.dart';
import '../../medications/domain/medication.dart';
import 'alarm_screen.dart';

/// Mantiene las alarmas del sistema al día con los datos y muestra la alarma
/// a pantalla completa cuando toca una medicina (aunque la app esté bloqueada con PIN).
class AlarmCoordinator extends ConsumerStatefulWidget {
  const AlarmCoordinator({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AlarmCoordinator> createState() => _AlarmCoordinatorState();
}

class _AlarmCoordinatorState extends ConsumerState<AlarmCoordinator> {
  Timer? _debounce;
  String? _showingKey;

  @override
  void initState() {
    super.initState();
    ref.listenManual(dueDoseProvider, (_, due) {
      if (due != null && _showingKey == null) _show(due);
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _scheduleSync() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), () {
      final meds = ref.read(medicationsProvider);
      final records = ref.read(doseRecordsProvider);
      final appts = ref.read(appointmentsProvider);
      if (!meds.hasValue || !records.hasValue || !appts.hasValue) return;
      AlarmService.sync(
        meds: meds.value!,
        records: records.value!,
        appointments: appts.value!,
        profile: ref.read(profileProvider).value,
        reminderHours: ref.read(settingsProvider).reminderHours,
      );
    });
  }

  void _show(DoseOccurrence d) {
    _showingKey = d.key;
    // Después del frame: no se puede navegar mientras se construye la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AlarmScreen(dose: d)));
      _showingKey = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    void sync(_, _) => _scheduleSync();
    ref.listen(medicationsProvider, sync);
    ref.listen(doseRecordsProvider, sync);
    ref.listen(appointmentsProvider, sync);
    ref.listen(profileProvider, sync);
    ref.listen(settingsProvider, sync);
    return widget.child;
  }
}
