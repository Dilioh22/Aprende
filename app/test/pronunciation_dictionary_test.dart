import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/audio_key.dart';

/// Valida el diccionario de pronunciaciones que usa `tools/gen_voz/generar.mjs`.
void main() {
  final archivo = File('../tools/gen_voz/pronunciaciones.json');
  final index =
      (jsonDecode(File('assets/audio/index.json').readAsStringSync())
              as Map<String, dynamic>)
          .keys
          .toSet();

  Map<String, dynamic> cargar() =>
      jsonDecode(archivo.readAsStringSync()) as Map<String, dynamic>;

  test('el diccionario existe y no está vacío', () {
    expect(archivo.existsSync(), isTrue);
    expect(cargar(), isNotEmpty);
  });

  test('cada clave tiene audio en el índice y su audioKey es válido', () {
    for (final clave in cargar().keys) {
      final k = audioKey(clave);
      expect(k, isNotEmpty, reason: 'audioKey vacío: "$clave"');
      expect(clave, clave.toLowerCase(), reason: 'minúsculas: "$clave"');
      expect(index, contains(k), reason: 'sin audio en el índice: "$clave"');
    }
  });

  test('ningún texto hablado está vacío', () {
    cargar().forEach((clave, valor) {
      final hablado = valor is Map ? valor['hablado'] : valor;
      expect(hablado, isA<String>(), reason: clave);
      expect((hablado as String).trim(), isNotEmpty, reason: clave);
    });
  });
}
