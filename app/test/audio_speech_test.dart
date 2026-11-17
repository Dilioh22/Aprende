import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/audio_speech.dart';
import 'package:silabilandia/core/speech/speech_service.dart';

class Tts implements SpeechService {
  final spoken = <String>[];
  int stops = 0;

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async => stops++;
}

class Clips implements ClipPlayer {
  final played = <String>[];
  int stops = 0;
  Exception? failWith;

  @override
  Future<void> play(String assetPath) async {
    if (failWith != null) throw failWith!;
    played.add(assetPath);
  }

  @override
  Future<void> stop() async => stops++;
}

void main() {
  late Tts tts;
  late Clips clips;
  late AudioSpeech speech;

  setUp(() {
    tts = Tts();
    clips = Clips();
    speech = AudioSpeech(
      fallback: tts,
      player: clips,
      loadIndex: () async => {
        'mama': 'v_mama.mp3',
        'muy_bien': 'v_muy_bien.mp3',
      },
    );
  });

  test(
    'usa el audio pregenerado cuando existe y no la voz del teléfono',
    () async {
      await speech.speak('mamá');
      await speech.speak('¡Muy bien!');
      expect(clips.played, ['audio/v_mama.mp3', 'audio/v_muy_bien.mp3']);
      expect(tts.spoken, isEmpty);
    },
  );

  test('sin audio para el texto cae a la voz del teléfono', () async {
    await speech.speak('anaconda');
    expect(clips.played, isEmpty);
    expect(tts.spoken, ['anaconda']);
  });

  test('si el reproductor falla cae a la voz del teléfono', () async {
    clips.failWith = Exception('sin audio');
    await speech.speak('mamá');
    expect(tts.spoken, ['mamá']);
  });

  test(
    'si el índice no carga cae a la voz del teléfono y reintenta después',
    () async {
      var intentos = 0;
      speech = AudioSpeech(
        fallback: tts,
        player: clips,
        loadIndex: () async {
          intentos++;
          if (intentos == 1) throw StateError('sin índice');
          return {'mama': 'v_mama.mp3'};
        },
      );
      await speech.speak('mamá');
      expect(tts.spoken, ['mamá']);
      await speech.speak('mamá');
      expect(clips.played, ['audio/v_mama.mp3']);
    },
  );

  test('una orden nueva cancela a la anterior que aún carga', () async {
    final index = Completer<Map<String, String>>();
    speech = AudioSpeech(
      fallback: tts,
      player: clips,
      loadIndex: () => index.future,
    );
    final first = speech.speak('mamá');
    final second = speech.speak('¡Muy bien!');
    index.complete({'mama': 'v_mama.mp3', 'muy_bien': 'v_muy_bien.mp3'});
    await Future.wait([first, second]);
    expect(clips.played, ['audio/v_muy_bien.mp3']);
  });

  test('stop detiene el audio y la voz del teléfono', () async {
    await speech.stop();
    expect(clips.stops, 1);
    expect(tts.stops, 1);
  });
}
