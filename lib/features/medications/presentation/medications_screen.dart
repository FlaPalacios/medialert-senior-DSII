import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets.dart';
import '../data/medications_repository.dart';
import '../domain/medication.dart';
import 'medication_form_screen.dart';

/// Pantalla 10 (RF10, RF11): lista de medicinas con días restantes y quién la indicó.
class MedicationsScreen extends ConsumerWidget {
  const MedicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    final meds = ref.watch(medicationsProvider).value ?? const <Medication>[];
    final active = meds.where((m) => m.isActiveOn(now)).toList();
    final ended = meds.where((m) => !m.isActiveOn(now)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Mis medicinas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MedicationFormScreen())),
        icon: const Icon(Icons.add, size: 30),
        label: const Text('Nueva medicina'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          const LimitsNotice(),
          const SectionTitle('Tomo ahora'),
          if (active.isEmpty)
            Text('No tiene medicinas registradas. Toque "Nueva medicina".', style: Theme.of(context).textTheme.bodyLarge),
          for (final m in active) MedicationCard(med: m),
          if (ended.isNotEmpty) ...[
            const SectionTitle('Suspendidas o terminadas'),
            for (final m in ended) MedicationCard(med: m, ended: true),
          ],
        ],
      ),
    );
  }
}

class MedicationCard extends StatelessWidget {
  const MedicationCard({super.key, required this.med, this.ended = false});
  final Medication med;
  final bool ended;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final days = med.daysLeft();
    final low = days != null && days <= 3;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicationFormScreen(existing: med))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBox(Icons.medication, color: ended ? Colors.grey : null),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(med.name, style: t.titleMedium),
                    Text(med.dose, style: t.bodyLarge),
                    Text(med.times.map(fmtHhmm).join(' · '), style: t.bodySmall),
                    if (med.prescriber != null) Text('Indicada por ${med.prescriber}', style: t.bodySmall),
                    if (ended && med.endDate != null) Text('Hasta el ${fmtDayShort(med.endDate!)}', style: t.bodySmall),
                    if (!ended && days != null)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: low ? AppColors.pendingBg : AppColors.takenBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          low
                              ? (days == 0 ? '¡Se acabó! Compre más' : 'Quedan $days ${days == 1 ? 'día' : 'días'}. Compre más')
                              : 'Quedan $days días',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: low ? AppColors.pendingText : AppColors.takenButton,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 30),
            ],
          ),
        ),
      ),
    );
  }
}
