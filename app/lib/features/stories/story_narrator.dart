import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/speech/audio_key.dart';
import 'package:silabilandia/core/speech/audio_speech.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/speech/track_player.dart';

/// Carga `assets/audio/tiempos.json`: clave de la frase -> milisegundo en que
/// empieza cada palabra. Lo escribe `tools/gen_voz/generar.mjs`.
Future<Map<String, List<int>>> loadWordTimes() async {
  final raw = await rootBundle.loadString('assets/audio/tiempos.json');
  return {
    for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
      e.key: List<int>.from(e.value as List),
  };
}

/// Lee una página en voz alta y avisa qué palabra suena.
///
/// Si la frase tiene audio con tiempos, suena entera. Si no, se lee palabra
/// por palabra con los audios sueltos, y la voz del dispositivo dice las que
/// no tengan.
class StoryNarrator {
  StoryNarrator({
    required this.player,
    required this.speech,
    this.loadIndex = loadAudioIndex,
    this.loadTimes = loadWordTimes,
  });

  final TrackPlayer player;
  final SpeechService speech;
  final Future<Map<String, String>> Function() loadIndex;
  final Future<Map<String, List<int>>> Function() loadTimes;

  /// Tope por clip: si el reproductor no avisa que terminó, se sigue.
  static const _maxWord = Duration(seconds: 4);
  static const _maxPage = Duration(seconds: 20);

  int _generation = 0;
  Completer<void>? _cancel;

  /// Lee [palabras]; [onWord] recibe la posición de cada una al sonar, y null
  /// al terminar. Una lectura nueva o [stop] cancela la anterior, que ya no
  /// avisa. Devuelve true si llegó al final.
  Future<bool> read(
    List<String> palabras,
    void Function(int? index) onWord,
  ) async {
    await stop();
    final mine = _generation;
    final cancel = _cancel = Completer<void>();
    bool active() => mine == _generation;

    var index = const <String, String>{};
    var times = const <String, List<int>>{};
    try {
      index = await loadIndex();
      times = await loadTimes();
    } on Object {
      // Sin lista de audios: lee la voz del dispositivo.
    }
    if (!active()) return false;

    final key = audioKey(palabras.join(' '));
    final file = index[key];
    final starts = times[key];
    var done = false;
    if (file != null && starts != null && starts.length == palabras.length) {
      done = await _play(
        file,
        _maxPage,
        cancel,
        onPosition: (t) {
          if (!active()) return;
          final i = starts.lastIndexWhere((s) => s <= t.inMilliseconds);
          if (i >= 0) onWord(i);
        },
      );
    }
    if (!done) {
      for (var i = 0; i < palabras.length; i++) {
        if (!active()) return false;
        onWord(i);
        final clip = index[audioKey(palabras[i])];
        if (clip != null && await _play(clip, _maxWord, cancel)) continue;
        if (!active()) return false;
        await speech.speak(palabras[i]);
        await _wait(
          Duration(milliseconds: 350 + 90 * palabras[i].length),
          cancel,
        );
      }
    }
    if (!active()) return false;
    onWord(null);
    return true;
  }

  Future<void> stop() async {
    _generation++;
    final cancel = _cancel;
    if (cancel != null && !cancel.isCompleted) cancel.complete();
    _cancel = null;
    try {
      await player.stop();
    } on Object {
      // Nada que detener.
    }
    await speech.stop();
  }

  /// Reproduce [file] y espera a que termine. False si no se pudo.
  Future<bool> _play(
    String file,
    Duration max,
    Completer<void> cancel, {
    void Function(Duration)? onPosition,
  }) async {
    final ended = Completer<void>();
    final subs = [
      player.completed.listen((_) {
        if (!ended.isCompleted) ended.complete();
      }),
      if (onPosition != null) player.position.listen(onPosition),
    ];
    try {
      await player.play('audio/$file');
      await _wait(max, cancel, or: ended.future);
      return true;
    } on Object {
      return false;
    } finally {
      for (final s in subs) {
        unawaited(s.cancel());
      }
    }
  }

  /// Espera [max], o menos si se cancela la lectura o termina [or].
  Future<void> _wait(
    Duration max,
    Completer<void> cancel, {
    Future<void>? or,
  }) async {
    final timeUp = Completer<void>();
    final timer = Timer(max, timeUp.complete);
    try {
      await Future.any([timeUp.future, cancel.future, ?or]);
    } finally {
      timer.cancel();
    }
  }
}

/// Crea el narrador de un cuento con el reproductor dado.
final storyNarratorFactoryProvider =
    Provider<StoryNarrator Function(TrackPlayer)>((ref) {
      final speech = ref.watch(speechServiceProvider);
      return (player) => StoryNarrator(player: player, speech: speech);
    });
