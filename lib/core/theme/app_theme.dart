import 'package:flutter/material.dart';

/// Paleta de la Guía de Estilo (Tabla 3 del informe).
abstract final class AppColors {
  static const primary = Color(0xFF015364); // botones principales, alarma, títulos
  static const background = Color(0xFFF8F8FF);
  static const surface = Color(0xFFFFFFFF); // tarjetas y campos
  static const text = Color(0xFF1F2937);
  static const textSecondary = Color(0xFF4B5563);

  static const takenIndicator = Color(0xFF10B981); // solo indicador, sin texto blanco
  static const takenButton = Color(0xFF047857); // "Ya la tomé"
  static const missedIndicator = Color(0xFFEF4444); // solo indicador
  static const danger = Color(0xFFB91C1C); // "Cancelar cita", "Borrar datos"
  static const pending = Color(0xFFF59E0B);
  static const pendingBg = Color(0xFFFEF3C7);
  static const pendingText = Color(0xFF92400E);
}

/// Tamaños mínimos de RNF01 y RNF02.
abstract final class AppSizes {
  static const body = 18.0;
  static const title = 24.0;
  static const alarmMedicine = 34.0;
  static const button = 19.0;
  static const buttonHeight = 56.0;
  static const gap = 8.0;
}

// shortcut: usa la fuente del sistema; agregar Nunito en assets/fonts cuando se descargue.
ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    surface: AppColors.surface,
    error: AppColors.danger,
  );
  const buttonText = TextStyle(fontSize: AppSizes.button, fontWeight: FontWeight.bold);
  const buttonSize = Size(double.infinity, AppSizes.buttonHeight);

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: const TextTheme(
      bodyLarge: TextStyle(fontSize: AppSizes.body, color: AppColors.text),
      bodyMedium: TextStyle(fontSize: AppSizes.body, color: AppColors.text),
      titleLarge: TextStyle(fontSize: AppSizes.title, fontWeight: FontWeight.bold, color: AppColors.text),
      headlineSmall: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.text),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize, textStyle: buttonText),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        textStyle: buttonText,
        side: const BorderSide(color: AppColors.primary, width: 2),
      ),
    ),
    cardTheme: const CardThemeData(color: AppColors.surface, margin: EdgeInsets.symmetric(vertical: AppSizes.gap)),
  );
}
