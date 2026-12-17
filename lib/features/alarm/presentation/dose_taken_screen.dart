import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../../home/home_shell.dart';
import '../../medications/data/medications_repository.dart';
import '../../medications/domain/medication.dart';
import 'week_screen.dart';

/// Pantalla 13: toma registrada.
class DoseTakenScreen extends ConsumerWidget {
  const DoseTakenScreen({super.key, required this.dose, required this.takenAt});
  final DoseOccurrence dose;
  final DateTime takenAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final name = ref.watch(profileProvider).value?.firstName;
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    final next = ref.watch(nextDoseProvider);
    final upcoming = next?.key == dose.key ? null : next;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 40),
            Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: const BoxDecoration(color: AppColors.takenButton, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 84),
              ),
            ),
            const SizedBox(height: 20),
            Text(name == null ? '¡Muy bien!' : '¡Muy bien, $name!', style: t.headlineMedium, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('${dose.med.name} registrada a las ${fmtTime(takenAt)}', style: t.bodyLarge, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            if (upcoming != null)
              EventCard(
                icon: Icons.medication,
                title: 'Siguiente: ${upcoming.med.name}',
                subtitle: '${relativeDay(upcoming.at, now)}, ${fmtTime(upcoming.at)} · ${upcoming.med.dose}',
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const WeekScreen())),
              child: const Text('Ver mi semana'),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: () => goHome(context, ref), child: const Text('Ir al inicio')),
          ],
        ),
      ),
    );
  }
}
