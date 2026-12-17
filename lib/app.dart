import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/settings.dart';
import 'core/theme/app_theme.dart';
import 'features/alarm/presentation/alarm_coordinator.dart';
import 'features/auth/presentation/auth_gate.dart';

class MediAlertApp extends ConsumerWidget {
  const MediAlertApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'MediAlert Senior',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(highContrast: s.highContrast),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // RF21 + RNF01: respeta la letra del sistema y le suma el tamaño elegido en Ajustes.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final scale = (mq.textScaler.scale(1) * s.textScale).clamp(1.0, 2.2);
        return MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(scale)), child: child!);
      },
      home: const AlarmCoordinator(child: AuthGate()),
    );
  }
}
