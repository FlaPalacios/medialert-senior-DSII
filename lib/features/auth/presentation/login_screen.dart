import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets.dart';
import '../data/auth_repository.dart';

/// RF03: ingreso con correo y contraseña como respaldo del PIN.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_email.text.contains('@') || _password.text.isEmpty) {
      showMessage(context, 'Escriba su correo y su contraseña.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).signIn(_email.text, _password.text);
      if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    if (!_email.text.contains('@')) {
      showMessage(context, 'Primero escriba su correo.');
      return;
    }
    try {
      await ref.read(authRepositoryProvider).resetPassword(_email.text);
      if (mounted) showMessage(context, 'Le enviamos un correo para crear una nueva contraseña.');
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ingresar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('Use el correo y la contraseña con los que creó su cuenta.', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 20),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Correo electrónico'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: !_showPassword,
            decoration: InputDecoration(
              labelText: 'Contraseña',
              suffixIcon: IconButton(
                tooltip: _showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña',
                icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _showPassword = !_showPassword),
              ),
            ),
            onSubmitted: (_) => _login(),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _busy ? null : _login,
            child: _busy ? const CircularProgressIndicator(color: Colors.white) : const Text('Ingresar'),
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: _forgot, child: const Text('Olvidé mi contraseña')),
        ],
      ),
    );
  }
}
