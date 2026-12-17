import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/settings.dart';
import '../../../core/widgets.dart';
import '../../home/home_shell.dart';
import '../data/appointments_repository.dart';
import '../domain/appointment.dart';

/// Pantallas 05-06 (RF05/RF07): asistente de cuatro pasos, una pregunta por pantalla.
class AppointmentWizard extends ConsumerStatefulWidget {
  const AppointmentWizard({super.key, this.existing, this.startStep = 0});
  final Appointment? existing;
  final int startStep;

  @override
  ConsumerState<AppointmentWizard> createState() => _AppointmentWizardState();
}

class _AppointmentWizardState extends ConsumerState<AppointmentWizard> {
  static const _reasons = ['Medicina general', 'Control de presión', 'Odontología', 'Oftalmología', 'Análisis de sangre'];
  static const _places = ['CIAM Cusco', 'C. S. Wanchaq', 'EsSalud Adolfo Guevara Velasco', 'Hospital Regional del Cusco'];

  late int _step = widget.startStep;
  late final _reason = TextEditingController(text: widget.existing?.reason);
  late final _place = TextEditingController(text: widget.existing?.place);
  late final _professional = TextEditingController(text: widget.existing?.professional);
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late DateTime _day = dateOnly(widget.existing?.dateTime ?? DateTime.now().add(const Duration(days: 1)));
  late int _hour = widget.existing?.dateTime.hour ?? 9;
  late int _minute = widget.existing?.dateTime.minute ?? 0;
  String? _error;

  @override
  void dispose() {
    for (final c in [_reason, _place, _professional, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime get _dateTime => DateTime(_day.year, _day.month, _day.day, _hour, _minute);

  String? _validate() => switch (_step) {
        0 when _reason.text.trim().isEmpty => 'Escriba o elija para qué es la cita.',
        1 when _place.text.trim().isEmpty => 'Escriba o elija dónde es la cita.',
        3 when !_dateTime.isAfter(DateTime.now()) => 'Esa hora ya pasó. Elija una hora más tarde.',
        _ => null,
      };

  void _next() {
    final error = _validate();
    setState(() => _error = error);
    if (error != null) return;
    if (_step < 3) {
      setState(() => _step++);
      return;
    }
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final base = widget.existing ?? Appointment(reason: '', place: '', dateTime: _dateTime);
    final appt = base.copyWith(
      reason: _reason.text.trim(),
      place: _place.text.trim(),
      dateTime: _dateTime,
      professional: opt(_professional),
      notes: opt(_notes),
    );
    ref.read(appointmentsRepositoryProvider)!.save(appt);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AppointmentSavedScreen(appointment: appt)));
  }

  void _back() => _step == 0 || _step == widget.startStep
      ? Navigator.pop(context)
      : setState(() {
          _step--;
          _error = null;
        });

  Widget _chips(List<String> options, TextEditingController target) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in options)
            ChoiceChip(
              label: Text(o, style: const TextStyle(fontSize: 17)),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              selected: target.text == o,
              onSelected: (_) => setState(() => target.text = o),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final today = dateOnly(DateTime.now());
    final (question, body) = switch (_step) {
      0 => (
          '¿Para qué es la cita?',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _reason,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Motivo o especialidad'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              Text('O elija una opción:', style: t.bodySmall),
              const SizedBox(height: 8),
              _chips(_reasons, _reason),
            ],
          ),
        ),
      1 => (
          '¿Dónde es la cita?',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _place,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Establecimiento de salud'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              Text('O elija una opción:', style: t.bodySmall),
              const SizedBox(height: 8),
              _chips(_places, _place),
              const SizedBox(height: 20),
              TextField(
                controller: _professional,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Doctor o profesional (opcional)'),
              ),
            ],
          ),
        ),
      2 => (
          '¿Qué día es la cita?',
          Card(
            child: CalendarDatePicker(
              initialDate: _day.isBefore(today) ? today : _day,
              firstDate: today, // RF05: no admite fechas pasadas
              lastDate: today.add(const Duration(days: 730)),
              onDateChanged: (d) => setState(() => _day = d),
            ),
          ),
        ),
      _ => (
          '¿A qué hora es la cita?',
          Column(
            children: [
              Text(capitalize(fmtDayLong(_day)), style: t.bodyLarge),
              const SizedBox(height: 12),
              TimeStepper(
                hour: _hour,
                minute: _minute,
                onChanged: (h, m) => setState(() {
                  _hour = h;
                  _minute = m;
                  _error = null;
                }),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _notes,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nota (opcional)', hintText: 'Ejemplo: ir en ayunas'),
              ),
            ],
          ),
        ),
    };

    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Nueva cita' : 'Cambiar cita')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          StepProgress(step: _step, total: 4),
          const SizedBox(height: 20),
          Text(question, style: t.headlineSmall),
          const SizedBox(height: 16),
          body,
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: t.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.error)),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: _back, child: const Text('Atrás'))),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(onPressed: _next, child: Text(_step < 3 ? 'Siguiente' : 'Guardar cita')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pantalla 07: confirmación de la cita guardada (RF13).
class AppointmentSavedScreen extends ConsumerWidget {
  const AppointmentSavedScreen({super.key, required this.appointment});
  final Appointment appointment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final hours = ref.watch(settingsProvider).reminderHours;
    final labels = [
      for (final h in hours)
        {...AppSettings.firstReminderOptions, ...AppSettings.secondReminderOptions}[h]!.toLowerCase(),
    ];
    final reminder = labels.isEmpty
        ? 'Los recordatorios de citas están apagados en Ajustes.'
        : 'Le avisaremos ${labels.join(' y ')}.';

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            const Center(child: IconBox(Icons.check_rounded, size: 110)),
            const SizedBox(height: 20),
            Text('¡Cita guardada!', style: t.headlineMedium, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            EventCard(
              icon: Icons.local_hospital,
              title: appointment.reason,
              subtitle: '${fmtDateTime(appointment.dateTime)}\n${appointment.place}',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.notifications_active, size: 30),
                const SizedBox(width: 10),
                Expanded(child: Text(reminder, style: t.bodyLarge)),
              ],
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () {
                ref.read(homeTabProvider.notifier).go(1);
                Navigator.popUntil(context, (r) => r.isFirst);
              },
              child: const Text('Ver mis citas'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: () => goHome(context, ref), child: const Text('Ir al inicio')),
          ],
        ),
      ),
    );
  }
}
