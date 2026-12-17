import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets.dart';
import '../../alarm/presentation/week_screen.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/presentation/appointment_detail_screen.dart';
import '../../auth/data/auth_repository.dart';
import '../../medications/data/medications_repository.dart';
import '../../medications/domain/medication.dart';
import '../../medications/presentation/dose_actions.dart';
import 'add_choice_screen.dart';

/// Pantalla 03 "Hoy" (RF18): responde "¿qué me toca?" sin ningún toque.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    final name = ref.watch(profileProvider).value?.firstName ?? '';
    final next = ref.watch(nextDoseProvider);
    final doses = ref.watch(todayDosesProvider);
    final appointments = ref.watch(appointmentsProvider).value ?? const <Appointment>[];
    final nextAppointment = appointments.where((a) => a.dateTime.isAfter(now)).firstOrNull;
    final todayAppointments = appointments.where((a) => sameDay(a.dateTime, now)).toList();
    // RF11: medicinas que alcanzan para 3 días o menos.
    final lowStock = (ref.watch(medicationsProvider).value ?? const <Medication>[])
        .where((m) => m.isActiveOn(now) && (m.daysLeft() ?? 99) <= 3)
        .toList();

    final items = <(DateTime, Widget)>[
      for (final d in doses)
        (
          d.at,
          EventCard(
            icon: Icons.medication,
            title: d.med.name,
            subtitle: '${fmtTime(d.at)} · ${d.med.dose}',
            trailing: StatusChip.dose(d.status(now)),
            onTap: d.status(now) == DoseStatus.taken ? null : () => _confirmTake(context, ref, d),
          ),
        ),
      for (final a in todayAppointments)
        (
          a.dateTime,
          EventCard(
            icon: Icons.local_hospital,
            title: a.reason,
            subtitle: '${fmtTime(a.dateTime)} · ${a.place}',
            trailing: const StatusChip.label('Cita'),
            onTap: () => _openAppointment(context, a),
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddChoiceScreen())),
        icon: const Icon(Icons.add, size: 30),
        label: const Text('Agregar'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            Text(capitalize(fmtDayLong(now)), style: t.bodySmall?.copyWith(fontSize: 18)),
            Row(
              children: [
                Expanded(child: Text(name.isEmpty ? 'Hola' : 'Hola, $name', style: t.headlineMedium)),
                SpeakButton(_summary(name, next, nextAppointment, now)),
              ],
            ),
            const SizedBox(height: 12),
            if (lowStock.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LimitsNotice(
                  text: 'Se está acabando: ${lowStock.map((m) => '${m.name} (${m.daysLeft()} '
                      '${m.daysLeft() == 1 ? 'día' : 'días'})').join(', ')}. Compre más pronto.',
                ),
              ),
            if (next != null) _NextDoseCard(dose: next, now: now),
            if (nextAppointment != null)
              EventCard(
                icon: Icons.local_hospital,
                title: nextAppointment.reason,
                subtitle: '${relativeDay(nextAppointment.dateTime, now)}, ${fmtTime(nextAppointment.dateTime)} · '
                    '${nextAppointment.place}',
                trailing: const StatusChip.label('Próxima cita'),
                onTap: () => _openAppointment(context, nextAppointment),
              ),
            const SectionTitle('Hoy'),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No tiene medicinas ni citas para hoy.\nToque "Agregar" para registrar una cita o una medicina.',
                  style: t.bodyLarge,
                ),
              ),
            for (final (_, w) in items) w,
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WeekScreen())),
              icon: const Icon(Icons.calendar_view_week),
              label: const Text('Ver mi semana'),
            ),
          ],
        ),
      ),
    );
  }

  static String _summary(String name, DoseOccurrence? next, Appointment? appt, DateTime now) {
    final parts = ['Hola $name. Hoy es ${fmtDayLong(now)}.'];
    if (next != null) parts.add('Su próxima medicina es ${next.med.name}, ${next.med.dose}, a las ${fmtTime(next.at)}.');
    if (appt != null) {
      parts.add('Su próxima cita es ${appt.reason}, ${relativeDay(appt.dateTime, now)} a las ${fmtTime(appt.dateTime)}, '
          'en ${appt.place}.');
    }
    if (next == null && appt == null) parts.add('No tiene medicinas ni citas pendientes.');
    return parts.join(' ');
  }

  static void _openAppointment(BuildContext context, Appointment a) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AppointmentDetailScreen(appointmentId: a.id)),
      );

  static Future<void> _confirmTake(BuildContext context, WidgetRef ref, DoseOccurrence d) async {
    final ok = await confirmAction(
      context,
      title: '¿Ya tomó ${d.med.name}?',
      message: '${d.med.dose}\nHora indicada: ${fmtTime(d.at)}',
      confirmLabel: 'Sí, ya la tomé',
    );
    if (ok && context.mounted) {
      takeDose(ref, d);
      showMessage(context, '${d.med.name} registrada como tomada.');
    }
  }
}

/// Tarjeta destacada con la próxima medicina.
class _NextDoseCard extends ConsumerWidget {
  const _NextDoseCard({required this.dose, required this.now});
  final DoseOccurrence dose;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = Theme.of(context).colorScheme.primary;
    final due = !now.isBefore(dose.at);
    const white = TextStyle(color: Colors.white);
    return Card(
      color: primary,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconBox(Icons.medication, color: Colors.white, background: Colors.white24),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Próxima medicina · ${relativeDay(dose.at, now) == 'Hoy' ? '' : '${relativeDay(dose.at, now)} '}'
                        '${fmtTime(dose.at)}',
                        style: white.copyWith(fontSize: 16),
                      ),
                      Text(dose.med.name, style: white.copyWith(fontSize: 26, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(dose.med.dose, style: white.copyWith(fontSize: 18)),
            if (due) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: primary),
                onPressed: () => TodayScreen._confirmTake(context, ref, dose),
                icon: const Icon(Icons.check),
                label: const Text('Ya la tomé'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
