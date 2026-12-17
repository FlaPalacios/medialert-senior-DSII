import 'package:flutter/material.dart';

import '../features/medications/domain/medication.dart';
import 'format.dart';
import 'services/speech.dart';
import 'theme/app_theme.dart';

/// Etiqueta de estado: tomada, pendiente, omitida o cita.
class StatusChip extends StatelessWidget {
  const StatusChip.dose(DoseStatus this.status, {super.key}) : label = null;
  const StatusChip.label(String this.label, {super.key}) : status = null;

  final DoseStatus? status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final (text, bg, fg) = switch (status) {
      DoseStatus.taken => ('Tomada', AppColors.takenBg, AppColors.takenButton),
      DoseStatus.pending => ('Pendiente', AppColors.pendingBg, AppColors.pendingText),
      DoseStatus.missed => ('Omitida', AppColors.missedBg, AppColors.danger),
      null => (label!, const Color(0xFFDBEAFE), const Color(0xFF1E3A8A)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 15)),
    );
  }
}

/// Cuadro con ícono para las tarjetas.
class IconBox extends StatelessWidget {
  const IconBox(this.icon, {super.key, this.color, this.background, this.size = 52});
  final IconData icon;
  final Color? color;
  final Color? background;
  final double size;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: color ?? primary, size: size * 0.55),
    );
  }
}

/// Tarjeta de evento (cita o toma).
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // Con letra grande la etiqueta va debajo para no apretar el título.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.15;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconBox(icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleMedium),
                    if (subtitle != null) Text(subtitle!, style: t.bodySmall),
                    if (stacked && trailing != null) Padding(padding: const EdgeInsets.only(top: 6), child: trailing),
                  ],
                ),
              ),
              if (!stacked && trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// RF28: aviso visible de límites de uso.
class LimitsNotice extends StatelessWidget {
  const LimitsNotice({super.key, this.text = limitsText});

  static const limitsText = 'MediAlert Senior no diagnostica, no receta, no cambia dosis '
      'y no reemplaza la indicación de su médico.';

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.pendingBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.pending),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.pendingText, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(color: AppColors.pendingText, fontSize: 17, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// RF17: botón "Escuchar".
class SpeakButton extends StatelessWidget {
  const SpeakButton(this.text, {super.key, this.light = false, this.expand = false});
  final String text;
  final bool light;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final style = light
        ? OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Theme.of(context).colorScheme.primary,
            side: BorderSide.none,
          )
        : null;
    return OutlinedButton.icon(
      style: (style ?? const ButtonStyle()).copyWith(
        minimumSize: WidgetStatePropertyAll(Size(expand ? double.infinity : 0, 52)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18)),
      ),
      onPressed: () => Speech.say(text),
      icon: const Icon(Icons.volume_up, size: 26),
      label: const Text('Escuchar'),
    );
  }
}

/// RNF07: confirmación antes de acciones que no se pueden deshacer.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actionsOverflowDirection: VerticalDirection.up,
      actionsOverflowButtonSpacing: 8,
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(c, false), child: const Text('No, volver')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: AppColors.danger) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Botón rojo con borde para acciones de riesgo (cancelar cita, borrar datos).
class DangerButton extends StatelessWidget {
  const DangerButton({super.key, required this.label, required this.icon, required this.onPressed});
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: const BorderSide(color: AppColors.danger, width: 2),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      );
}

/// Selector de hora con botones de más y menos (sin relojes difíciles de usar).
class TimeStepper extends StatelessWidget {
  const TimeStepper({super.key, required this.hour, required this.minute, required this.onChanged});
  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final time = DateTime(2000, 1, 1, hour, minute);
    void add(int minutes) {
      final n = time.add(Duration(minutes: minutes));
      onChanged(n.hour, n.minute);
    }

    Widget row(String label, int step) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _StepButton(icon: Icons.remove, label: 'Menos', onTap: () => add(-step)),
            SizedBox(width: 130, child: Text(label, textAlign: TextAlign.center, style: t.titleMedium)),
            _StepButton(icon: Icons.add, label: 'Más', onTap: () => add(step)),
          ],
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(fmtTime(time), style: t.headlineMedium?.copyWith(fontSize: 44)),
        const SizedBox(height: 16),
        row('Hora', 60),
        const SizedBox(height: 12),
        row('Minutos', 15),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: SizedBox(
          width: 72,
          height: 64,
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(72, 64), padding: EdgeInsets.zero),
            onPressed: onTap,
            child: Icon(icon, size: 34),
          ),
        ),
      );
}

/// Barra de progreso del asistente paso a paso.
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, required this.total});
  final int step;
  final int total;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Paso ${step + 1} de $total', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: (step + 1) / total, minHeight: 10),
          ),
        ],
      );
}

/// Encabezado de sección.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Text(text, style: Theme.of(context).textTheme.titleLarge),
      );
}
