import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Razón de contraste WCAG 2.x entre dos colores opacos.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  // Fondos sobre los que la app escribe texto o pone iconos.
  final fondos = <String, Color>{
    for (var i = 0; i < Tokens.optionColors.length; i++)
      'optionColors[$i]': Tokens.optionColors[i],
    'success': Tokens.success,
    'danger': Tokens.danger,
    'lockedGrey': Tokens.lockedGrey,
    'blueAction': Tokens.blueAction,
    'accent': Tokens.accent,
    for (var i = 0; i < Tokens.worldAccents.length; i++)
      'worldAccents[$i]': Tokens.worldAccents[i],
  };

  group('contraste del texto con el color que la app elige', () {
    fondos.forEach((nombre, bg) {
      test('$nombre: texto >= 4.5:1', () {
        expect(contrast(bg, Tokens.onColor(bg)), greaterThanOrEqualTo(4.5));
      });
    });
  });

  group('colores que llegan de los datos del nivel', () {
    for (final hex in [
      0xFFE8505B,
      0xFFF08A24,
      0xFF8E6BD8,
      0xFF3A86FF,
      0xFF2A9D8F,
    ]) {
      test('0x${hex.toRadixString(16)} ajustado: texto >= 4.5:1', () {
        final bg = Tokens.accessibleFill(Color(hex));
        expect(contrast(bg, Tokens.onColor(bg)), greaterThanOrEqualTo(4.5));
      });
    }
  });

  test('onColor elige el texto de mayor contraste (blanco o tinta)', () {
    expect(Tokens.onColor(Tokens.lockedGrey), Tokens.ink);
    expect(Tokens.onColor(Tokens.danger), Tokens.white);
  });

  test('el rojo de error no se confunde con la opción roja', () {
    expect(
      contrast(Tokens.danger, Tokens.optionColors[2]),
      greaterThanOrEqualTo(1.4),
    );
  });
}
