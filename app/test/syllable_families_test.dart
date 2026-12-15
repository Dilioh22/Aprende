import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Niveles que NO traen las cinco vocales a propósito: son pares ortográficos
/// complementarios (ca co cu / ce ci; ga go gu / gue gui / ge gi; que qui).
const excepciones = {'c', 'g', 'gu', 'ce', 'qu', 'ge'};
const vocales = ['a', 'e', 'i', 'o', 'u'];

void main() {
  test('toda familia consonante + vocales trae las cinco vocales', () {
    final libro = jsonDecode(
      File('assets/books/silabilandia/niveles.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final incompletos = <String>[];
    for (final n in (libro['niveles'] as List).cast<Map<String, dynamic>>()) {
      final id = n['id'] as String;
      final silabas = (n['silabas'] as List).cast<String>();
      final esFamilia = silabas.length >= 2 &&
          silabas.every((s) => s.length == 2) &&
          silabas.every((s) => s[0] == silabas.first[0]) &&
          !vocales.contains(silabas.first[0]);
      if (!esFamilia || excepciones.contains(id)) continue;
      final finales = silabas.map((s) => s[1]).toSet();
      final faltan = vocales.where((v) => !finales.contains(v)).toList();
      if (faltan.isNotEmpty) incompletos.add('$id: faltan ${faltan.join(",")}');
    }
    expect(incompletos, isEmpty);
  });
}
