import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../medications/data/medications_repository.dart';
import '../../medications/domain/medication.dart';

/// Pantalla 14 (RF20): historial semanal de tomas y citas.
class WeekScreen extends ConsumerStatefulWidget {
  const WeekScreen({super.key});

  @override
  ConsumerState<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends ConsumerState<WeekScreen> {
  int _weeksBack = 0; // hay registros de las últimas 5 semanas

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    final end = dateOnly(now).subtract(Duration(days: 7 * _weeksBack)).add(const Duration(hours: 23, minutes: 59));
    final start = dateOnly(end).subtract(const Duration(days: 6));
    final doses = dosesBetween(
      ref.watch(medicationsProvider).value ?? const [],
      ref.watch(doseRecordsProvider).value ?? const {},
      start,
      end,
    );
    final past = doses.where((d) => d.at.isBefore(now)).toList();
    final onTime = past.where((d) => d.takenOnTime).length;
    final missed = past.where((d) => d.status(now) == DoseStatus.missed).toList();
    final appts = (ref.watch(appointmentsProvider).value ?? const [])
        .where((a) => !a.dateTime.isBefore(start) && !a.dateTime.isAfter(end) && a.dateTime.isBefore(now))
        .toList();
    final attended = appts.where((a) => a.attended == true).length;
    final days = [for (var i = 0; i < 7; i++) start.add(Duration(days: i))];

    return Scaffold(
      appBar: AppBar(title: const Text('Mi semana')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Semana anterior',
                iconSize: 34,
                onPressed: _weeksBack < 4 ? () => setState(() => _weeksBack++) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  'Del ${DateFormat("d 'de' MMMM", 'es').format(start)} al ${DateFormat("d 'de' MMMM", 'es').format(end)}',
                  style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: 'Semana siguiente',
                iconSize: 34,
                onPressed: _weeksBack > 0 ? () => setState(() => _weeksBack--) : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final day in days)
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            capitalize(DateFormat('EEE', 'es').format(day).replaceAll('.', '')),
                            style: t.bodySmall?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text('${day.day}', style: t.bodySmall),
                          const SizedBox(height: 6),
                          for (final d in doses.where((d) => sameDay(d.at, day))) _DoseMark(dose: d, now: now),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _Legend(icon: Icons.check, color: AppColors.takenButton, bg: AppColors.takenBg, text: 'Tomada'),
              _Legend(icon: Icons.close, color: AppColors.danger, bg: AppColors.missedBg, text: 'Omitida'),
              _Legend(icon: Icons.schedule, color: AppColors.pendingText, bg: AppColors.pendingBg, text: 'Pendiente'),
            ],
          ),
          const SizedBox(height: 16),
          EventCard(
            icon: Icons.verified,
            title: past.isEmpty ? 'Sin tomas esta semana' : '$onTime de ${past.length} tomas a tiempo',
            subtitle: 'Citas de la semana: $attended ${attended == 1 ? 'asistida' : 'asistidas'} de ${appts.length}',
          ),
          if (missed.isNotEmpty) ...[
            const SectionTitle('Tomas omitidas'),
            for (final d in missed)
              EventCard(
                icon: Icons.medication,
                title: d.med.name,
                subtitle: '${capitalize(fmtDayShort(d.at))}, ${fmtTime(d.at)}',
                trailing: const StatusChip.dose(DoseStatus.missed),
              ),
          ],
        ],
      ),
    );
  }
}

class _DoseMark extends StatelessWidget {
  const _DoseMark({required this.dose, required this.now});
  final DoseOccurrence dose;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final (icon, color, bg, label) = switch (dose.status(now)) {
      DoseStatus.taken => (Icons.check, AppColors.takenButton, AppColors.takenBg, 'tomada'),
      DoseStatus.missed => (Icons.close, AppColors.danger, AppColors.missedBg, 'omitida'),
      DoseStatus.pending => (Icons.schedule, AppColors.pendingText, AppColors.pendingBg, 'pendiente'),
    };
    return Semantics(
      label: '${dose.med.name} ${fmtTime(dose.at)} $label',
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: color, size: 26),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.icon, required this.color, required this.bg, required this.text});
  final IconData icon;
  final Color color;
  final Color bg;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 6),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}
