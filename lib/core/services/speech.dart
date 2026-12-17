import 'package:flutter_tts/flutter_tts.dart';

/// RF17: lectura en voz alta con la voz del teléfono (sin internet).
abstract final class Speech {
  static final _tts = FlutterTts();
  static bool _ready = false;

  static Future<void> say(String text) async {
    if (!_ready) {
      await _tts.setLanguage('es-US');
      await _tts.setSpeechRate(0.45);
      _ready = true;
    }
    await _tts.stop();
    await _tts.speak(text);
  }

  static Future<void> stop() => _tts.stop();
}
