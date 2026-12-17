import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets.dart';
import '../data/auth_repository.dart';
import '../domain/user_profile.dart';

/// RF01: registro del adulto mayor con contacto opcional del cuidador.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, required this.consentAt});
  final DateTime consentAt;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _year = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _cgName = TextEditingController();
  final _cgPhone = TextEditingController();
  bool _showPassword = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _year, _email, _password, _cgName, _cgPhone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final phone = _cgPhone.text.trim();
    try {
      await ref.read(authRepositoryProvider).register(
            email: _email.text,
            password: _password.text,
            profile: UserProfile(
              name: _name.text.trim(),
              birthYear: int.tryParse(_year.text.trim()),
              caregiverName: _cgName.text.trim().isEmpty ? null : _cgName.text.trim(),
              caregiverPhone: phone.isEmpty ? null : phone,
              consentAt: widget.consentAt,
            ),
          );
      if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final thisYear = DateTime.now().year;
    return Scaffold(
      appBar: AppBar(title: const Text('Crear mi cuenta')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Su nombre', hintText: 'Ejemplo: Rosa Quispe'),
              validator: (v) => (v ?? '').trim().length < 2 ? 'Escriba su nombre.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _year,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(labelText: 'Año en que nació', hintText: 'Ejemplo: 1955', counterText: ''),
              validator: (v) {
                final y = int.tryParse((v ?? '').trim());
                return (y == null || y < 1900 || y > thisYear) ? 'Escriba el año con 4 números, por ejemplo 1955.' : null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                helperText: 'Le servirá si olvida su PIN o cambia de celular.',
              ),
              validator: (v) => (v ?? '').contains('@') ? null : 'Escriba un correo válido, con @.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              obscureText: !_showPassword,
              decoration: InputDecoration(
                labelText: 'Contraseña',
                helperText: 'Al menos 6 letras o números.',
                suffixIcon: IconButton(
                  tooltip: _showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña',
                  icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _showPassword = !_showPassword),
                ),
              ),
              validator: (v) => (v ?? '').length < 6 ? 'Use al menos 6 letras o números.' : null,
            ),
            const SectionTitle('Familiar o cuidador (opcional)'),
            Text(
              'Si lo agrega, podrá recibir un mensaje cuando olvide una medicina. Usted lo decide en Ajustes.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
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
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy ? const CircularProgressIndicator(color: Colors.white) : const Text('Crear mi cuenta'),
            ),
          ],
        ),
      ),
    );
  }
}
