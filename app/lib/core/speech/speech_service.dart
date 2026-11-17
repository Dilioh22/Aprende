import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:silabilandia/core/speech/audio_speech.dart';

/// Voz de la app. Hoy es sintética; más adelante puede reemplazarse por
/// audios grabados sin tocar las actividades.
abstract interface class SpeechService {
  Future<void> speak(String text);
  Future<void> stop();
}

/// Voz sintética del dispositivo (`flutter_tts`) en español, lenta para niños.
///
/// Los fallos de voz se ignoran a propósito: que el dispositivo no tenga voz
/// no debe romper el juego.
class FlutterTtsSpeech implements SpeechService {
  FlutterTtsSpeech() : _tts = FlutterTts();

  final FlutterTts _tts;
  bool _configured = false;

  Future<void> _configure() async {
    if (_configured) return;
    _configured = true;
    try {
      await _tts.setLanguage('es-ES');
      await _tts.setSpeechRate(0.4);
      await _tts.setPitch(1.1);
    } on Object {
      // Sin voz disponible: se sigue sin audio.
    }
  }

  @override
  Future<void> speak(String text) async {
    try {
      await _configure();
      await _tts.stop();
      await _tts.speak(text);
    } on Object {
      // Ver nota de la clase.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } on Object {
      // Ver nota de la clase.
    }
  }
}

/// Voz neuronal pregenerada; la voz del dispositivo queda como respaldo.
final speechServiceProvider = Provider<SpeechService>((ref) {
  final service = AudioSpeech(
    fallback: FlutterTtsSpeech(),
    player: AudioplayersClipPlayer(),
  );
  ref.onDispose(service.stop);
  return service;
});
