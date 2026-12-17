import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets.dart';
import '../data/appointments_repository.dart';
import '../domain/appointment.dart';
import 'appointment_wizard.dart';

/// Pantalla 09 (RF06, RF07, RF08, RF30): detalle de cita.
class AppointmentDetailScreen extends ConsumerWidget {
  const AppointmentDetailScreen({super.key, required this.appointmentId});
  final String appointmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    final a = (ref.watch(appointmentsProvider).value ?? const <Appointment>[])
        .where((x) => x.id == appointmentId)
        .firstOrNull;
    if (a == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Esta cita ya no existe.')));
    }
    final isPast = !a.dateTime.isAfter(now);
    final repo = ref.read(appointmentsRepositoryProvider)!;

    Widget info(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBox(icon, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(label, style: t.bodySmall), Text(value, style: t.titleMedium)],
                ),
              ),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de cita')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text(a.reason, style: t.headlineSmall),
          const SizedBox(height: 16),
          info(Icons.event, 'Fecha y hora', fmtDateTime(a.dateTime)),
          info(Icons.local_hospital, 'Lugar', a.place),
          if (a.professional != null) info(Icons.person, 'Profesional', a.professional!),
          if (a.notes != null) info(Icons.sticky_note_2_outlined, 'Mi nota', a.notes!),
          SpeakButton(
            'Cita de ${a.reason}, ${fmtDateTime(a.dateTime)}, en ${a.place}. ${a.notes ?? ''}',
            expand: true,
          ),
          const SizedBox(height: 20),
          if (isPast) ...[
            Text('¿Asistió a esta cita?', style: t.titleLarge),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ToggleButton(
                    label: 'Sí, asistí',
                    selected: a.attended == true,
                    onPressed: () => repo.setAttended(a.id, true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ToggleButton(
                    label: 'No asistí',
                    selected: a.attended == false,
                    onPressed: () => repo.setAttended(a.id, false),
                  ),
                ),
              ],
            ),
          ] else ...[
            FilledButton.icon(
              onPressed: () => launchUrl(
                Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': '${a.place}, Cusco'}),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.directions),
              label: const Text('Cómo llegar'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AppointmentWizard(existing: a, startStep: 2)),
              ),
              icon: const Icon(Icons.edit_calendar),
              label: const Text('Cambiar fecha u hora'),
            ),
            const SizedBox(height: 12),
            DangerButton(
              label: 'Cancelar cita',
              icon: Icons.event_busy,
              onPressed: () async {
                final ok = await confirmAction(
                  context,
                  title: '¿Cancelar esta cita?',
                  message: '${a.reason}\n${fmtDateTime(a.dateTime)}\n\nSe borrará la cita y sus recordatorios.',
                  confirmLabel: 'Sí, cancelar',
                  danger: true,
                );
                if (ok && context.mounted) {
                  repo.delete(a.id);
                  Navigator.pop(context);
                  showMessage(context, 'Cita cancelada.');
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({required this.label, required this.selected, required this.onPressed});
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => selected
      ? FilledButton.icon(onPressed: onPressed, icon: const Icon(Icons.check), label: Text(label))
      : OutlinedButton(onPressed: onPressed, child: Text(label));
}
