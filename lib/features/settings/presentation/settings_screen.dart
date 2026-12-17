import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../../core/providers.dart';
import '../../../core/services/alarm_service.dart';
import '../../../core/services/speech.dart';
import '../../../core/settings.dart';
import '../../../core/widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/user_profile.dart';
import 'profile_screen.dart';

/// Pantalla 15 (RF21-RF24, RF27): ajustes.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final profile = ref.watch(profileProvider).value;

    Widget switchTile(String title, String? subtitle, bool value, ValueChanged<bool> onChanged) => Card(
          child: SwitchListTile(
            title: Text(title, style: t.titleMedium),
            subtitle: subtitle == null ? null : Text(subtitle, style: t.bodySmall),
            value: value,
            onChanged: onChanged,
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          const SectionTitle('Tamaño de letra'),
          Row(
            children: [
              for (final MapEntry(key: scale, value: label) in AppSettings.textScales.entries)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: scale == s.textScale
                        ? FilledButton(
                            style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                            onPressed: () {},
                            child: Text(label, textAlign: TextAlign.center),
                          )
                        : OutlinedButton(
                            style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                            onPressed: () => notifier.save(s.copyWith(textScale: scale)),
                            child: Text(label, textAlign: TextAlign.center),
                          ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text('Vista previa: así se verá el texto de la aplicación.', style: t.bodyLarge),
            ),
          ),
          const SectionTitle('Ver y escuchar'),
          switchTile('Alto contraste', 'Colores más fuertes para ver mejor', s.highContrast,
              (v) => notifier.save(s.copyWith(highContrast: v))),
          switchTile('Leer en voz alta las alarmas', 'La app dice el nombre de la medicina', s.voice,
              (v) => notifier.save(s.copyWith(voice: v))),
          OutlinedButton.icon(
            onPressed: () => Speech.say('Hola. Así suena la voz de MediAlert Senior.'),
            icon: const Icon(Icons.record_voice_over),
            label: const Text('Probar la voz'),
          ),
          const SectionTitle('Alarmas y avisos'),
          OutlinedButton.icon(
            onPressed: () async {
              await AlarmService.testAlarm();
              if (context.mounted) showMessage(context, 'La alarma de prueba sonará en 10 segundos.');
            },
            icon: const Icon(Icons.alarm),
            label: const Text('Probar la alarma'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('La alarma usa el volumen de alarma del teléfono.', style: t.bodySmall),
          ),
          _ReminderPicker(
            label: 'Primer aviso de citas',
            value: s.firstReminderHours,
            options: AppSettings.firstReminderOptions,
            onChanged: (v) => notifier.save(s.copyWith(firstReminderHours: v)),
          ),
          const SizedBox(height: 12),
          _ReminderPicker(
            label: 'Segundo aviso de citas',
            value: s.secondReminderHours,
            options: AppSettings.secondReminderOptions,
            onChanged: (v) => notifier.save(s.copyWith(secondReminderHours: v)),
          ),
          const SectionTitle('Ingreso'),
          switchTile('Ingresar con huella', 'Además del PIN. Usted decide.', s.biometric, (v) async {
            if (v) {
              final auth = LocalAuthentication();
              final ok = await auth.isDeviceSupported() &&
                  await auth.authenticate(localizedReason: 'Confirme su huella para activarla').catchError((_) => false);
              if (!ok) {
                if (context.mounted) showMessage(context, 'No se pudo activar. Revise que el celular tenga una huella registrada.');
                return;
              }
            }
            notifier.save(s.copyWith(biometric: v));
          }),
          const SectionTitle('Mi familiar'),
          _CaregiverCard(profile: profile),
          const SectionTitle('Mis datos'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person, size: 32),
              title: Text(profile?.name ?? '', style: t.titleMedium),
              subtitle: Text(profile?.birthYear == null ? 'Toque para editar' : 'Nació en ${profile!.birthYear}',
                  style: t.bodySmall),
              trailing: const Icon(Icons.edit),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.translate, size: 32),
              title: Text('Idioma: Español', style: t.titleMedium),
              subtitle: Text('Quechua: próximamente', style: t.bodySmall),
            ),
          ),
          const SizedBox(height: 12),
          const LimitsNotice(),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await confirmAction(
                context,
                title: '¿Cerrar sesión?',
                message: 'Sus datos quedan guardados. Para volver a entrar necesitará su correo y su contraseña.',
                confirmLabel: 'Sí, cerrar sesión',
              );
              if (ok) {
                await AlarmService.cancelAll();
                await ref.read(authRepositoryProvider).signOut();
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
          ),
          const SizedBox(height: 12),
          DangerButton(label: 'Borrar todos mis datos', icon: Icons.delete_forever, onPressed: () => _deleteAll(context, ref)),
        ],
      ),
    );
  }

  /// RF27 con doble confirmación (RNF07).
  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final ok = await confirmAction(
      context,
      title: '¿Borrar todos sus datos?',
      message: 'Se borrarán su cuenta, sus citas, sus medicinas y su historial. No se puede deshacer.',
      confirmLabel: 'Sí, borrar todo',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final password = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Escriba su contraseña'),
        content: TextField(
          controller: password,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Contraseña'),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(c, false), child: const Text('No, volver')),
          const SizedBox(height: 8),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Borrar todo')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await AlarmService.cancelAll();
      await ref.read(authRepositoryProvider).deleteAccount(password.text);
      await ref.read(prefsProvider).clear();
    } catch (e) {
      if (context.mounted) showMessage(context, authErrorMessage(e));
    } finally {
      password.dispose();
    }
  }
}

class _ReminderPicker extends StatelessWidget {
  const _ReminderPicker({required this.label, required this.value, required this.options, required this.onChanged});
  final String label;
  final int value;
  final Map<int, String> options;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        style: Theme.of(context).textTheme.bodyLarge,
        items: [for (final e in options.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
        onChanged: (v) => onChanged(v!),
      );
}

/// RF24/RF25: familiar vinculado con autorización revocable y aviso por SMS.
class _CaregiverCard extends ConsumerWidget {
  const _CaregiverCard({required this.profile});
  final UserProfile? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final p = profile;
    final hasPhone = p?.caregiverPhone?.isNotEmpty ?? false;
    final uid = ref.watch(uidProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconBox(Icons.family_restroom),
                const SizedBox(width: 12),
                Expanded(
                  child: hasPhone
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p!.caregiverName ?? 'Mi familiar', style: t.titleMedium),
                            Text(p.caregiverPhone!, style: t.bodyLarge),
                          ],
                        )
                      : Text('No tiene un familiar vinculado.', style: t.bodyLarge),
                ),
              ],
            ),
            if (hasPhone) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Avisarle por mensaje si olvido una medicina', style: t.bodyLarge),
                subtitle: Text('Puede quitar este permiso cuando quiera.', style: t.bodySmall),
                value: p!.caregiverAuthorized,
                onChanged: (v) async {
                  if (v && !await AlarmService.requestSmsPermission()) {
                    if (context.mounted) showMessage(context, 'Sin el permiso de mensajes no podemos avisar a su familiar.');
                    return;
                  }
                  ref.read(authRepositoryProvider).setCaregiverAuthorized(uid!, v);
                },
              ),
              if (p.caregiverAuthorized)
                OutlinedButton.icon(
                  onPressed: () async {
                    final sent = await AlarmService.sendSms(
                      p.caregiverPhone!,
                      'MediAlert Senior: ${p.firstName} le agregó como familiar. '
                      'Le avisaremos si olvida una medicina.',
                    );
                    if (context.mounted) {
                      showMessage(context, sent ? 'Mensaje de prueba enviado.' : 'No se pudo enviar el mensaje.');
                    }
                  },
                  icon: const Icon(Icons.sms),
                  label: const Text('Enviar mensaje de prueba'),
                ),
            ],
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
              child: Text(hasPhone ? 'Cambiar datos del familiar' : 'Agregar un familiar'),
            ),
          ],
        ),
      ),
    );
  }
}
