import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Higiene del sistema de diseño: los colores, sombras y tamaños de letra
/// viven en `core/theme/tokens.dart`, no repetidos por las pantallas.
String _norm(String ruta) => ruta.split(Platform.pathSeparator).join('/');

List<File> _fuentes() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .where((f) => !_norm(f.path).endsWith('core/theme/tokens.dart'))
    .toList();

List<String> _buscar(RegExp patron, Set<String> excepciones) {
  final hallazgos = <String>[];
  for (final f in _fuentes()) {
    final ruta = _norm(f.path);
    if (excepciones.any(ruta.endsWith)) continue;
    final lineas = f.readAsLinesSync();
    for (var i = 0; i < lineas.length; i++) {
      final l = lineas[i];
      if (l.trimLeft().startsWith('//')) continue;
      if (patron.hasMatch(l)) hallazgos.add('$ruta:${i + 1}: ${l.trim()}');
    }
  }
  return hallazgos;
}

void main() {
  // Excepciones justificadas: colores que llegan de los datos del nivel o son
  // un lienzo de dibujo propio.
  const excepcionesColor = <String>{};

  test('no quedan Color(0x...) fuera de tokens.dart', () {
    final h = _buscar(RegExp(r'Color\(0x'), excepcionesColor);
    expect(h, isEmpty, reason: h.join('\n'));
  });

  test('no quedan sombras Colors.black* sueltas fuera de tokens.dart', () {
    final h = _buscar(
        RegExp(r'Colors\.black(12|26|38|54)?\b'), excepcionesColor);
    expect(h, isEmpty, reason: h.join('\n'));
  });

  test('no quedan fontSize numéricos literales: se usa la escala de tokens', () {
    final h = _buscar(RegExp(r'fontSize:\s*[0-9]'), excepcionesColor);
    expect(h, isEmpty, reason: h.join('\n'));
  });

  test('la escala tipográfica nunca baja de 18 para lo que lee el niño', () {
    for (final v in [
      Tokens.fontSmall,
      Tokens.fontBody,
      Tokens.fontTitle,
      Tokens.fontHeading,
      Tokens.fontDisplay,
      Tokens.fontBig,
      Tokens.fontHero,
    ]) {
      expect(v, greaterThanOrEqualTo(18));
    }
  });
}
