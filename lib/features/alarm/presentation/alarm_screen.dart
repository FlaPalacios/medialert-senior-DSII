import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/services/speech.dart';
import '../../../core/settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets.dart';
import '../../medications/domain/medication.dart';
import '../../medications/presentation/dose_actions.dart';
import 'dose_taken_screen.dart';

/// Pantalla 12 (RF14, RF15, RF17): alarma a pantalla completa.
class AlarmScreen extends ConsumerStatefulWidget {
  const AlarmScreen({super.key, required this.dose});
  final DoseOccurrence dose;

  @override
  ConsumerState<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends ConsumerState<AlarmScreen> {
  DoseOccurrence get d => widget.dose;

  String get _speech => 'Hora de su medicina. ${d.med.name}. ${d.med.dose}.';

  @override
  void initState() {
    super.initState();
    if (ref.read(settingsProvider).voice) {
      Future.delayed(const Duration(milliseconds: 600), () => Speech.say(_speech));
    }
  }

  @override
  void dispose() {
    Speech.stop();
    super.dispose();
  }

  void _taken() {
    takeDose(ref, d);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => DoseTakenScreen(dose: d, takenAt: DateTime.now())));
  }

  void _snooze() {
    snoozeDose(ref, d);
    Navigator.pop(context);
    showMessage(context, 'Le recordaremos en 10 minutos.');
  }

  @override
  Widget build(BuildContext context) {
    // Si nadie responde, a los 30 minutos la toma queda omitida (RF16) y la alarma se cierra.
    ref.listen(nowProvider, (_, now) {
      if (now.value != null && d.status(now.value!) == DoseStatus.missed && mounted) Navigator.pop(context);
    });
    final primary = Theme.of(context).colorScheme.primary;
    const white = TextStyle(color: Colors.white);
    final left = maxSnoozes - (d.record?.snoozes ?? 0);
    return PopScope(
      canPop: false, // hay que elegir una opción
      child: Scaffold(
        backgroundColor: primary,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight - 48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      children: [
                        Text(
                          '${capitalize(fmtDayLong(d.at))} · ${fmtTime(d.at)}',
                          style: white.copyWith(fontSize: 18),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 28),
                        const IconBox(Icons.medication_rounded, size: 110, color: Colors.white, background: Colors.white24),
                        const SizedBox(height: 24),
                        Text('Hora de su medicina', style: white.copyWith(fontSize: 28, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Text(
                          d.med.name,
                          textAlign: TextAlign.center,
                          style: white.copyWith(fontSize: AppSizes.alarmMedicine, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        Text(d.med.dose, textAlign: TextAlign.center, style: white.copyWith(fontSize: 22)),
                        const SizedBox(height: 20),
                        SpeakButton(_speech, light: true),
                      ],
                    ),
                    Column(
                      children: [
                        const SizedBox(height: 32),
                        SizedBox(
                          height: 76,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.takenButton,
                              minimumSize: const Size(double.infinity, 76),
                              textStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                            ),
                            onPressed: _taken,
                            icon: const Icon(Icons.check_rounded, size: 34),
                            label: const Text('Ya la tomé'),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (d.canSnooze)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              side: BorderSide.none,
                              minimumSize: const Size(double.infinity, 60),
                            ),
                            onPressed: _snooze,
                            icon: const Icon(Icons.alarm),
                            label: Text('Recordar en 10 minutos${left < maxSnoozes ? ' ($left)' : ''}'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
