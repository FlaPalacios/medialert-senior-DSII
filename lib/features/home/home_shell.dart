import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/alarm_service.dart';
import '../../core/settings.dart';
import '../appointments/presentation/appointments_screen.dart';
import '../medications/presentation/medications_screen.dart';
import '../settings/presentation/settings_screen.dart';
import '../today/presentation/today_screen.dart';

class HomeTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void go(int i) => state = i;
}

final homeTabProvider = NotifierProvider<HomeTabNotifier, int>(HomeTabNotifier.new);

/// Cuatro secciones fijas con texto e ícono (RNF04, RNF05).
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _askPermissionsOnce());
  }

  /// La primera vez explica por qué se piden los permisos de alarma.
  Future<void> _askPermissionsOnce() async {
    final prefs = ref.read(prefsProvider);
    if (prefs.getBool('permissionsAsked') ?? false) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: const Text('Permiso para las alarmas'),
        content: const Text(
          'Para que la alarma de sus medicinas suene y aparezca aunque el celular esté bloqueado, '
          'el teléfono le pedirá permiso. Por favor, toque "Permitir".',
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Entendido'))],
      ),
    );
    await AlarmService.requestPermissions();
    await prefs.setBool('permissionsAsked', true);
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(homeTabProvider);
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: const [TodayScreen(), AppointmentsScreen(), MedicationsScreen(), SettingsScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: ref.read(homeTabProvider.notifier).go,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Hoy'),
          NavigationDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event), label: 'Citas'),
          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication),
            label: 'Medicinas',
          ),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Ajustes'),
        ],
      ),
    );
  }
}

/// Atajo usado por varias pantallas para volver a "Hoy".
void goHome(BuildContext context, WidgetRef ref) {
  ref.read(homeTabProvider.notifier).go(0);
  Navigator.popUntil(context, (r) => r.isFirst);
}
