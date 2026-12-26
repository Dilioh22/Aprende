import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/audio_key.dart';
import 'package:silabilandia/domain/games/emotion.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/domain/games/letter_names.dart';

/// Las frases de Juegos, Crear y Trazar salen del código. Para pasarlas al
/// generador de voz: `ACTUALIZAR=1 flutter test test/game_speech_test.dart`.
void main() {
  final lista = File('../tools/gen_voz/textos_juegos.json');
  final frases = allGameSpeech().toList();

  test('textos_juegos.json tiene las frases del código', () {
    if (Platform.environment['ACTUALIZAR'] == '1') {
      lista.writeAsStringSync(
        '${const JsonEncoder.withIndent(' ').convert(frases)}\n',
      );
    }
    expect(jsonDecode(lista.readAsStringSync()), frases);
  });

  test('cada frase tiene su audio', () {
    final index =
        jsonDecode(File('assets/audio/index.json').readAsStringSync())
            as Map<String, dynamic>;
    expect([
      for (final f in frases)
        if (!index.containsKey(audioKey(f))) f,
    ], isEmpty);
  });

  test('dos frases distintas no comparten audio', () {
    expect(frases.map(audioKey).toSet().length, frases.length);
  });

  test('las letras y las caras se dicen bien', () {
    expect(sayLetter('Ñ'), 'La letra eñe');
    expect(sayPickFace(Emotion.enojado), 'Toca la cara enojada');
    expect(
      saySituation(kSituations.first),
      'Se le cayó el helado. ¿Cómo se siente?',
    );
  });
}
