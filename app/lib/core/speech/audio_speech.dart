import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:silabilandia/core/speech/audio_key.dart';
import 'package:silabilandia/core/speech/speech_service.dart';

/// Reproduce un clip de audio incluido en la app (ruta relativa a `assets/`).
abstract interface class ClipPlayer {
  Future<void> play(String assetPath);
  Future<void> stop();
}

/// [ClipPlayer] real, con un único reproductor reutilizado.
class AudioplayersClipPlayer implements ClipPlayer {
  final AudioPlayer _player = AudioPlayer();

  @override
  Future<void> play(String assetPath) async {
    await _player.stop();
    await _player.play(AssetSource(assetPath));
  }

  @override
  Future<void> stop() => _player.stop();
}

/// Carga la lista de claves de audio disponibles (`assets/audio/index.json`).
Future<Map<String, String>> loadAudioIndex() async {
  final raw = await rootBundle.loadString('assets/audio/index.json');
  return (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
}

/// Voz con audios pregenerados (voz neuronal). Si un texto no tiene audio, o
/// algo falla, usa la voz sintética del dispositivo como respaldo.
class AudioSpeech implements SpeechService {
  AudioSpeech({
    required this.fallback,
    required this.player,
    this.loadIndex = loadAudioIndex,
  });

  final SpeechService fallback;
  final ClipPlayer player;
  final Future<Map<String, String>> Function() loadIndex;

  Future<Map<String, String>>? _keys;

  /// Cada orden nueva cancela a la anterior: si el niño toca rápido, solo
  /// suena lo último.
  int _generation = 0;

  @override
  Future<void> speak(String text) async {
    final mine = ++_generation;
    try {
      final keys = await (_keys ??= loadIndex());
      if (mine != _generation) return;
      final key = audioKey(text);
      final file = keys[key];
      if (file != null) {
        await fallback.stop();
        if (mine != _generation) return;
        await player.play('audio/$file');
        return;
      }
    } on Object {
      // Sin audio o reproductor roto: se usa la voz del dispositivo.
      _keys = null;
    }
    if (mine != _generation) return;
    try {
      await player.stop();
    } on Object {
      // Nada que detener.
    }
    await fallback.speak(text);
  }

  @override
  Future<void> stop() async {
    _generation++;
    try {
      await player.stop();
    } on Object {
      // Ver nota de speak.
    }
    await fallback.stop();
  }
}
