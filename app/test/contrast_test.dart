import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/features/lesson/dashed_slots.dart';
import 'package:silabilandia/features/lesson/option_button.dart';

/// Razón de contraste WCAG 2.x entre dos colores opacos.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  fichasLegibles();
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

/// Las fichas de texto que el niño ve sobre un fondo de color deben leerse.
void fichasLegibles() {
  testWidgets('las fichas verdes colocadas tienen texto >= 4.5:1', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DashedSlots(placed: ['ma'], placeholder: 'toca'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    final chip = tester.widget<Container>(
      find
          .ancestor(of: find.text('ma'), matching: find.byType(Container))
          .first,
    );
    final bg = (chip.decoration! as BoxDecoration).color!;
    final fg = tester.widget<Text>(find.text('ma')).style!.color!;
    expect(contrast(bg, fg), greaterThanOrEqualTo(4.5));
  });

  for (var i = 0; i < Tokens.optionColors.length; i++) {
    testWidgets('OptionButton con optionColors[$i]: texto >= 4.5:1', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OptionButton(
              label: 'ma',
              color: Tokens.optionColors[i],
              onTap: () {},
            ),
          ),
        ),
      );
      final fg = tester.widget<Text>(find.text('ma')).style!.color!;
      expect(contrast(Tokens.optionColors[i], fg), greaterThanOrEqualTo(4.5));
    });
  }
}
