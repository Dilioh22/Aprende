import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/audio_key.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/domain/math/math_speech.dart';
import 'package:silabilandia/domain/math/number_words.dart';

/// Las frases de Matemáticas salen del código. Para pasarlas al generador de
/// voz: `ACTUALIZAR=1 flutter test test/math_speech_test.dart`.
void main() {
  final lista = File('../tools/gen_voz/textos_matematicas.json');
  final frases = allMathSpeech().toList();

  test('textos_matematicas.json tiene las frases del código', () {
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
    final sin = [
      for (final f in frases)
        if (!index.containsKey(audioKey(f))) f,
    ];
    expect(sin, isEmpty);
  });

  test('dos frases distintas no comparten audio', () {
    expect(frases.map(audioKey).toSet().length, frases.length);
  });

  test('los números se escriben bien', () {
    expect(
      [0, 1, 16, 22, 30, 31, 45, 99, 100].map(numberWord),
      [
        'cero', 'uno', 'dieciséis', 'veintidós', 'treinta', //
        'treinta y uno', 'cuarenta y cinco', 'noventa y nueve', 'cien',
      ],
    );
    expect(() => numberWord(101), throwsRangeError);
  });

  test('las cantidades concuerdan en género y número', () {
    expect(MathItem.manzana.cantidad(1), 'una manzana');
    expect(MathItem.pez.cantidad(1), 'un pez');
    expect(MathItem.corazon.cantidad(3), 'tres corazones');
    expect(sayHowMany(MathItem.flor), '¿Cuántas flores hay?');
    expect(sayHowMany(MathItem.pato), '¿Cuántos patos hay?');
  });
}
