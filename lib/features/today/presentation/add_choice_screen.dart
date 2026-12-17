import 'package:flutter/material.dart';

import '../../appointments/presentation/appointment_wizard.dart';
import '../../medications/presentation/medication_form_screen.dart';

/// Pantalla 04: "¿Qué desea agregar?" con dos opciones grandes.
class AddChoiceScreen extends StatelessWidget {
  const AddChoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    Widget option(IconData icon, String label, bool filled, Widget screen) {
      void open() => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => screen));
      final content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 52, color: filled ? Colors.white : primary),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ],
      );
      return SizedBox(
        height: 150,
        width: double.infinity,
        child: filled
            ? FilledButton(onPressed: open, child: content)
            : OutlinedButton(onPressed: open, child: content),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('¿Qué desea agregar?')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            option(Icons.local_hospital, 'Una cita médica', true, const AppointmentWizard()),
            const SizedBox(height: 20),
            option(Icons.medication, 'Un medicamento', false, const MedicationFormScreen()),
          ],
        ),
      ),
    );
  }
}
