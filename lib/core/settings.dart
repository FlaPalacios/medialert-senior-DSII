import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Se sobreescribe en main() con la instancia ya cargada.
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

/// Preferencias del dispositivo (RF13, RF17, RF21, RF22, RF03).
class AppSettings {
  const AppSettings({
    this.textScale = 1.0,
    this.highContrast = false,
    this.voice = true,
    this.biometric = false,
    this.firstReminderHours = 24,
    this.secondReminderHours = 2,
  });

  /// RF21: tres tamaños de letra.
  static final textScales = <double, String>{1.0: 'Normal', 1.2: 'Grande', 1.4: 'Muy grande'};
  static const firstReminderOptions = {0: 'Sin aviso', 24: '1 día antes', 48: '2 días antes'};
  static const secondReminderOptions = {0: 'Sin aviso', 1: '1 hora antes', 2: '2 horas antes', 3: '3 horas antes'};

  final double textScale;
  final bool highContrast;
  final bool voice;
  final bool biometric;
  final int firstReminderHours;
  final int secondReminderHours;

  List<int> get reminderHours => [firstReminderHours, secondReminderHours].where((h) => h > 0).toList();

  AppSettings copyWith({
    double? textScale,
    bool? highContrast,
    bool? voice,
    bool? biometric,
    int? firstReminderHours,
    int? secondReminderHours,
  }) =>
      AppSettings(
        textScale: textScale ?? this.textScale,
        highContrast: highContrast ?? this.highContrast,
        voice: voice ?? this.voice,
        biometric: biometric ?? this.biometric,
        firstReminderHours: firstReminderHours ?? this.firstReminderHours,
        secondReminderHours: secondReminderHours ?? this.secondReminderHours,
      );
}

class SettingsNotifier extends Notifier<AppSettings> {
  SharedPreferences get _p => ref.read(prefsProvider);

  @override
  AppSettings build() {
    final p = ref.watch(prefsProvider);
    const d = AppSettings();
    return AppSettings(
      textScale: p.getDouble('textScale') ?? d.textScale,
      highContrast: p.getBool('highContrast') ?? d.highContrast,
      voice: p.getBool('voice') ?? d.voice,
      biometric: p.getBool('biometric') ?? d.biometric,
      firstReminderHours: p.getInt('firstReminderHours') ?? d.firstReminderHours,
      secondReminderHours: p.getInt('secondReminderHours') ?? d.secondReminderHours,
    );
  }

  void save(AppSettings s) {
    state = s;
    _p
      ..setDouble('textScale', s.textScale)
      ..setBool('highContrast', s.highContrast)
      ..setBool('voice', s.voice)
      ..setBool('biometric', s.biometric)
      ..setInt('firstReminderHours', s.firstReminderHours)
      ..setInt('secondReminderHours', s.secondReminderHours);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
