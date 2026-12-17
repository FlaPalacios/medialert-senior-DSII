import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets.dart';
import '../data/appointments_repository.dart';
import '../domain/appointment.dart';
import 'appointment_detail_screen.dart';
import 'appointment_wizard.dart';

/// Pantalla 08 (RF06): citas próximas y pasadas ordenadas por fecha.
class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    final all = ref.watch(appointmentsProvider).value ?? const <Appointment>[];
    final upcoming = all.where((a) => a.dateTime.isAfter(now)).toList();
    final past = all.where((a) => !a.dateTime.isAfter(now)).toList().reversed.toList();

    Widget card(Appointment a, {required bool isPast}) => EventCard(
          icon: Icons.local_hospital,
          title: a.reason,
          subtitle: '${relativeDay(a.dateTime, now)}, ${fmtTime(a.dateTime)}\n${a.place}',
          trailing: isPast
              ? StatusChip.label(switch (a.attended) { true => 'Asistí', false => 'No asistí', null => 'Pasada' })
              : null,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AppointmentDetailScreen(appointmentId: a.id)),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Mis citas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppointmentWizard())),
        icon: const Icon(Icons.add, size: 30),
        label: const Text('Nueva cita'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          const SectionTitle('Próximas'),
          if (upcoming.isEmpty)
            Text('No tiene citas próximas. Toque "Nueva cita" para registrar una.',
                style: Theme.of(context).textTheme.bodyLarge),
          for (final a in upcoming) card(a, isPast: false),
          if (past.isNotEmpty) ...[
            const SectionTitle('Pasadas'),
            for (final a in past) card(a, isPast: true),
          ],
        ],
      ),
    );
  }
}
