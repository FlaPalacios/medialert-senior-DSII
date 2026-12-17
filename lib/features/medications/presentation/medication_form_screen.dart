import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/widgets.dart';
import '../data/medications_repository.dart';
import '../domain/medication.dart';

/// Pantalla 11 (RF09, RF10, RF11): registrar o editar una medicina tal como figura en la receta.
class MedicationFormScreen extends ConsumerStatefulWidget {
  const MedicationFormScreen({super.key, this.existing});
  final Medication? existing;

  @override
  ConsumerState<MedicationFormScreen> createState() => _MedicationFormScreenState();
}

class _MedicationFormScreenState extends ConsumerState<MedicationFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Medication? _e = widget.existing;
  late final _name = TextEditingController(text: _e?.name);
  late final _dose = TextEditingController(text: _e?.dose);
  late final _prescriber = TextEditingController(text: _e?.prescriber);
  late final _stock = TextEditingController(text: _e?.stock?.toString());
  late final _units = TextEditingController(text: (_e?.unitsPerDose ?? 1).toString());
  late List<String> _times = List.of(_e?.times ?? const ['08:00']);
  // Si empieza hoy, las tomas cuentan desde ahora (las de horas ya pasadas no salen como omitidas).
  late DateTime _start = _e?.startDate ?? DateTime.now();
  late DateTime? _end = _e?.endDate;
  late bool _trackStock = _e?.stock != null;

  @override
  void dispose() {
    for (final c in [_name, _dose, _prescriber, _stock, _units]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addTime() async {
    var (h, m) = (_times.isEmpty ? (8, 0) : parseHhmm(_times.last));
    h = (h + 12) % 24;
    final picked = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('¿A qué hora la toma?'),
          content: TimeStepper(hour: h, minute: m, onChanged: (nh, nm) => set(() => (h, m) = (nh, nm))),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(c), child: const Text('Volver')),
            const SizedBox(height: 8),
            FilledButton(onPressed: () => Navigator.pop(c, hhmm(h, m)), child: const Text('Agregar horario')),
          ],
        ),
      ),
    );
    if (picked != null && !_times.contains(picked)) setState(() => _times = [..._times, picked]..sort());
  }

  Future<DateTime?> _pickDate(DateTime initial, DateTime first) => showDatePicker(
        context: context,
        initialDate: initial.isBefore(first) ? first : initial,
        firstDate: first,
        lastDate: DateTime.now().add(const Duration(days: 3650)),
      );

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_times.isEmpty) {
      showMessage(context, 'Agregue al menos un horario.');
      return;
    }
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    ref.read(medicationsRepositoryProvider)!.save(Medication(
          id: _e?.id ?? '',
          name: _name.text.trim(),
          dose: _dose.text.trim(),
          times: _times,
          startDate: _start,
          endDate: _end,
          prescriber: opt(_prescriber),
          stock: _trackStock ? int.tryParse(_stock.text.trim()) : null,
          unitsPerDose: _trackStock ? (int.tryParse(_units.text.trim()) ?? 1).clamp(1, 20) : 1,
        ));
    Navigator.pop(context);
    showMessage(context, '${_name.text.trim()} guardada. Le avisaremos a la hora de cada toma.');
  }

  Future<void> _suspend() async {
    final ok = await confirmAction(
      context,
      title: '¿Suspender ${_e!.name}?',
      message: 'Ya no sonarán sus alarmas. Su historial se conserva. Hágalo solo si su médico se lo indicó.',
      confirmLabel: 'Sí, suspender',
      danger: true,
    );
    if (ok && mounted) {
      ref.read(medicationsRepositoryProvider)!.suspend(_e.id);
      Navigator.pop(context);
      showMessage(context, '${_e.name} suspendida.');
    }
  }

  Future<void> _delete() async {
    final ok = await confirmAction(
      context,
      title: '¿Borrar ${_e!.name}?',
      message: 'Se borrará esta medicina de la lista. No se puede deshacer.',
      confirmLabel: 'Sí, borrar',
      danger: true,
    );
    if (ok && mounted) {
      ref.read(medicationsRepositoryProvider)!.delete(_e.id);
      Navigator.pop(context);
      showMessage(context, '${_e.name} borrada.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final active = _e == null || _e.isActiveOn(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: Text(_e == null ? 'Nueva medicina' : 'Editar medicina')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre de la medicina', hintText: 'Ejemplo: Losartán 50 mg'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escriba el nombre.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _dose,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Dosis (como dice la receta)',
                hintText: 'Ejemplo: 1 tableta después de cenar',
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escriba la dosis como figura en la receta.' : null,
            ),
            const SizedBox(height: 12),
            const LimitsNotice(
              text: 'Escriba la dosis tal como figura en su receta. La app no calcula ni cambia dosis.',
            ),
            const SectionTitle('Horarios'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final time in _times)
                  InputChip(
                    label: Text(fmtHhmm(time), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                    padding: const EdgeInsets.all(8),
                    deleteButtonTooltipMessage: 'Quitar horario',
                    onDeleted: () => setState(() => _times = List.of(_times)..remove(time)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(onPressed: _addTime, icon: const Icon(Icons.alarm_add), label: const Text('Agregar horario')),
            const SectionTitle('Fechas'),
            _DateRow(
              label: 'Empieza',
              value: capitalize(fmtDayLong(_start)),
              onTap: () async {
                final d = await _pickDate(_start, DateTime(2000));
                if (d != null) setState(() => _start = sameDay(d, DateTime.now()) ? DateTime.now() : d);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Tiene fecha de fin', style: t.bodyLarge),
              value: _end != null,
              onChanged: (v) async {
                if (!v) return setState(() => _end = null);
                final d = await _pickDate(_start.add(const Duration(days: 7)), _start);
                if (d != null) setState(() => _end = DateTime(d.year, d.month, d.day, 23, 59));
              },
            ),
            if (_end != null)
              _DateRow(
                label: 'Termina',
                value: capitalize(fmtDayLong(_end!)),
                onTap: () async {
                  final d = await _pickDate(_end!, _start);
                  if (d != null) setState(() => _end = DateTime(d.year, d.month, d.day, 23, 59));
                },
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _prescriber,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: '¿Quién la indicó? (opcional)', hintText: 'Ejemplo: Dra. Mamani'),
            ),
            const SectionTitle('Cantidad'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Avisarme cuando se esté acabando', style: t.bodyLarge),
              value: _trackStock,
              onChanged: (v) => setState(() => _trackStock = v),
            ),
            if (_trackStock) ...[
              TextFormField(
                controller: _stock,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '¿Cuántas pastillas o unidades tiene?'),
                validator: (v) => _trackStock && int.tryParse((v ?? '').trim()) == null ? 'Escriba un número.' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _units,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '¿Cuántas toma cada vez?'),
                validator: (v) => _trackStock && (int.tryParse((v ?? '').trim()) ?? 0) < 1 ? 'Escriba un número.' : null,
              ),
            ],
            const SizedBox(height: 28),
            FilledButton(onPressed: _save, child: const Text('Guardar medicina')),
            if (_e != null) ...[
              const SizedBox(height: 12),
              if (active) DangerButton(label: 'Suspender tratamiento', icon: Icons.pause_circle_outline, onPressed: _suspend),
              if (!active) DangerButton(label: 'Borrar medicina', icon: Icons.delete_outline, onPressed: _delete),
            ],
          ],
        ),
      ),
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({required this.label, required this.value, required this.onTap});
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          minVerticalPadding: 12,
          leading: const Icon(Icons.calendar_month, size: 30),
          title: Text(label, style: Theme.of(context).textTheme.bodySmall),
          subtitle: Text(value, style: Theme.of(context).textTheme.titleMedium),
          trailing: const Text('Cambiar', style: TextStyle(fontSize: 17, decoration: TextDecoration.underline)),
          onTap: onTap,
        ),
      );
}
