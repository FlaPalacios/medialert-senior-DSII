import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/user_profile.dart';

/// RF04: consultar y modificar los datos personales y el contacto del cuidador.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final UserProfile? _p = ref.read(profileProvider).value;
  late final _name = TextEditingController(text: _p?.name);
  late final _year = TextEditingController(text: _p?.birthYear?.toString());
  late final _cgName = TextEditingController(text: _p?.caregiverName);
  late final _cgPhone = TextEditingController(text: _p?.caregiverPhone);

  @override
  void dispose() {
    for (final c in [_name, _year, _cgName, _cgPhone]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final phone = opt(_cgPhone);
    ref.read(authRepositoryProvider).saveProfile(
          ref.read(uidProvider)!,
          UserProfile(
            name: _name.text.trim(),
            birthYear: int.tryParse(_year.text.trim()),
            caregiverName: opt(_cgName),
            caregiverPhone: phone,
            // Al quitar el celular se quita también la autorización.
            caregiverAuthorized: phone != null && (_p?.caregiverAuthorized ?? false),
          ),
        );
    Navigator.pop(context);
    showMessage(context, 'Datos guardados.');
  }

  @override
  Widget build(BuildContext context) {
    final thisYear = DateTime.now().year;
    return Scaffold(
      appBar: AppBar(title: const Text('Mis datos')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Su nombre'),
              validator: (v) => (v ?? '').trim().length < 2 ? 'Escriba su nombre.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _year,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(labelText: 'Año en que nació', counterText: ''),
              validator: (v) {
                if ((v ?? '').trim().isEmpty) return null;
                final y = int.tryParse(v!.trim());
                return (y == null || y < 1900 || y > thisYear) ? 'Escriba el año con 4 números.' : null;
              },
            ),
            const SectionTitle('Familiar o cuidador'),
            TextFormField(
              controller: _cgName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre del familiar'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _cgPhone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Celular del familiar', hintText: 'Ejemplo: 984123456'),
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                return (v ?? '').trim().isEmpty || digits.length >= 9 ? null : 'El celular debe tener 9 números.';
              },
            ),
            const SizedBox(height: 28),
            FilledButton(onPressed: _save, child: const Text('Guardar mis datos')),
          ],
        ),
      ),
    );
  }
}
