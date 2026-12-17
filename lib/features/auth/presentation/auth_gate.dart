import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../home/home_shell.dart';
import '../data/auth_repository.dart';
import 'pin_screen.dart';
import 'welcome_screen.dart';

/// Decide qué mostrar: bienvenida, crear PIN, ingresar PIN o la app.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const loading = Scaffold(body: Center(child: CircularProgressIndicator()));
    final user = ref.watch(authStateProvider);
    if (user.isLoading) return loading;
    if (user.value == null) return const WelcomeScreen();

    final pin = ref.watch(storedPinProvider);
    if (pin.isLoading) return loading;
    if (pin.value == null) return const PinScreen(create: true);
    if (!ref.watch(unlockedProvider)) return const PinScreen();
    return const HomeShell();
  }
}
