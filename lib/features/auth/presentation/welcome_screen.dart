import 'package:flutter/material.dart';

import '../../../core/widgets.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Pantalla 01: bienvenida con consentimiento informado (RF02) y aviso de límites (RF28).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const _points = [
    (Icons.person_outline, 'Guardamos su nombre, su año de nacimiento, sus citas y sus medicinas.'),
    (Icons.notifications_active_outlined, 'Los usamos solo para recordarle sus citas y la hora de sus medicinas.'),
    (Icons.delete_outline, 'Puede borrar todos sus datos cuando quiera, desde Ajustes.'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final readAloud = [
      'Bienvenido a MediAlert Senior.',
      for (final p in _points) p.$2,
      LimitsNotice.limitsText,
    ].join(' ');

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          children: [
            Row(
              children: [
                Image.asset('assets/logo.png', width: 76, semanticLabel: 'Logo de MediAlert Senior'),
                const SizedBox(width: 14),
                Expanded(child: Text('MediAlert Senior', style: t.headlineSmall)),
              ],
            ),
            const SizedBox(height: 20),
            Text('Bienvenido', style: t.headlineMedium),
            const SizedBox(height: 8),
            Text('Antes de empezar, esto es lo que necesita saber:', style: t.bodyLarge),
            const SizedBox(height: 16),
            for (final (icon, text) in _points)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBox(icon, size: 44),
                    const SizedBox(width: 12),
                    Expanded(child: Text(text, style: t.bodyLarge)),
                  ],
                ),
              ),
            const LimitsNotice(),
            const SizedBox(height: 16),
            SpeakButton(readAloud, expand: true),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => RegisterScreen(consentAt: DateTime.now())),
              ),
              child: const Text('Acepto y quiero empezar'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              child: const Text('Ya tengo cuenta'),
            ),
          ],
        ),
      ),
    );
  }
}
