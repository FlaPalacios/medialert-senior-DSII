import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
  static const takenBg = Color(0xFFD1FAE5);
  static const missedBg = Color(0xFFFEE2E2);

  // RF22: alto contraste (no lo define el informe; propuesta propia, todo supera 7:1).
  static const hcPrimary = Color(0xFF003845);
  static const hcText = Color(0xFF000000);
}

/// Tamaños mínimos de RNF01 y RNF02.
abstract final class AppSizes {
  static const body = 18.0;
  static const title = 24.0;
  static const alarmMedicine = 34.0;
  static const button = 19.0;
  static const buttonHeight = 56.0;
  static const gap = 8.0;
  static const radius = 16.0;
}

ThemeData buildAppTheme({bool highContrast = false}) {
  final primary = highContrast ? AppColors.hcPrimary : AppColors.primary;
  final text = highContrast ? AppColors.hcText : AppColors.text;
  final secondaryText = highContrast ? AppColors.hcText : AppColors.textSecondary;
  final background = highContrast ? Colors.white : AppColors.background;
  final border = highContrast ? const BorderSide(color: Colors.black, width: 2) : BorderSide.none;

  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: primary,
    onPrimary: Colors.white,
    surface: AppColors.surface,
    onSurface: text,
    onSurfaceVariant: secondaryText,
    error: AppColors.danger,
  );
  final buttonText = GoogleFonts.nunito(fontSize: AppSizes.button, fontWeight: FontWeight.w800);
  const buttonSize = Size(double.infinity, AppSizes.buttonHeight);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radius));

  final base = TextTheme(
    bodyLarge: TextStyle(fontSize: AppSizes.body, color: text),
    bodyMedium: TextStyle(fontSize: AppSizes.body, color: text),
    bodySmall: TextStyle(fontSize: 16, color: secondaryText),
    labelLarge: const TextStyle(fontSize: AppSizes.button, fontWeight: FontWeight.bold),
    titleMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: text),
    titleLarge: TextStyle(fontSize: AppSizes.title, fontWeight: FontWeight.w800, color: text),
    headlineSmall: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: text),
    headlineMedium: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: text),
  );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    textTheme: GoogleFonts.nunitoTextTheme(base),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: primary,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: GoogleFonts.nunito(fontSize: AppSizes.title, fontWeight: FontWeight.w800, color: text),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize, textStyle: buttonText, shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        textStyle: buttonText,
        shape: shape,
        foregroundColor: primary,
        side: BorderSide(color: primary, width: 2),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: primary,
        textStyle: buttonText.copyWith(decoration: TextDecoration.underline),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      extendedTextStyle: buttonText,
    ),
    chipTheme: ChipThemeData(labelStyle: GoogleFonts.nunito(fontSize: 17, color: text)),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: highContrast ? 0 : 1,
      margin: const EdgeInsets.symmetric(vertical: AppSizes.gap / 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radius), side: border),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      labelStyle: TextStyle(fontSize: AppSizes.body, color: secondaryText),
      floatingLabelStyle: TextStyle(fontSize: AppSizes.body, color: primary),
      helperStyle: TextStyle(fontSize: 15, color: secondaryText),
      errorStyle: const TextStyle(fontSize: 16, color: AppColors.danger),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: highContrast ? Colors.black : const Color(0xFF9CA3AF), width: highContrast ? 2 : 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 76,
      backgroundColor: AppColors.surface,
      indicatorColor: primary.withValues(alpha: 0.15),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => GoogleFonts.nunito(
          fontSize: 16,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
          color: s.contains(WidgetState.selected) ? primary : text,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(size: 30, color: s.contains(WidgetState.selected) ? primary : secondaryText),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primary : null),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      contentTextStyle: GoogleFonts.nunito(fontSize: AppSizes.body, color: Colors.white),
    ),
    dialogTheme: DialogThemeData(
      titleTextStyle: GoogleFonts.nunito(fontSize: AppSizes.title, fontWeight: FontWeight.w800, color: text),
      contentTextStyle: GoogleFonts.nunito(fontSize: AppSizes.body, color: text),
    ),
  );
}
