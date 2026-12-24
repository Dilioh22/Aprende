import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/letras/letras_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';

void main() {
  Widget app(String texto, {bool quieto = false, Object? jugada}) =>
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: quieto),
          child: Center(
            child: Letras3d(jugada: jugada, child: Text(texto)),
          ),
        ),
      );

  Letras3dState estado(WidgetTester tester) =>
      tester.state(find.byType(Letras3d));

  Future<void> cargar(WidgetTester tester, Widget w) async {
    await tester.pumpWidget(w);
    for (var i = 0; i < 40 && !estado(tester).listo; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  testWidgets('las letras saltan una vez y quedan quietas', (tester) async {
    await cargar(tester, app('ñu'));
    expect(estado(tester).listo, isTrue);
    expect(estado(tester).enMovimiento, isTrue);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(estado(tester).enMovimiento, isFalse);
    expect(find.text('ñu'), findsOneWidget);

    // Al cambiar la jugada saltan otra vez.
    await tester.pumpWidget(app('ñu', jugada: 1));
    await tester.pump();
    expect(estado(tester).enMovimiento, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('con "quitar animaciones" salen en 3D pero quietas', (
    tester,
  ) async {
    await cargar(tester, app('ma', quieto: true));
    expect(estado(tester).listo, isTrue);
    expect(estado(tester).enMovimiento, isFalse);
  });

  testWidgets('un signo sin versión 3D deja el texto normal', (tester) async {
    await cargar(tester, app('Seguir ▶'));
    expect(estado(tester).listo, isFalse);
    expect(find.text('Seguir ▶'), findsOneWidget);
  });

  for (final letra in [LetterStyle.upper, LetterStyle.cursive]) {
    testWidgets('en ${letra.name} conserva la letra elegida y salta', (
      tester,
    ) async {
      await cargar(
        tester,
        MaterialApp(
          home: LetterStyleScope(
            letterStyle: letra,
            child: const Letras3d(
              child: LetterText('mamá', style: TextStyle(fontSize: 30)),
            ),
          ),
        ),
      );
      expect(estado(tester).listo, isTrue);
      expect(estado(tester).enMovimiento, isTrue);
      expect(find.text(letra.show('mamá')), findsOneWidget);
      // La cursiva va unida: se ve el texto, no letras sueltas.
      final texto = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(Letras3d),
          matching: find.byType(Opacity),
        ),
      );
      expect(texto.opacity, letra == LetterStyle.cursive ? 1 : 0);
      await tester.pumpAndSettle();
    });
  }

  testWidgets('el lector de pantalla lee el texto igual', (tester) async {
    final semantica = tester.ensureSemantics();
    await cargar(tester, app('pa'));
    expect(find.bySemanticsLabel('pa'), findsOneWidget);
    await tester.pumpAndSettle();
    semantica.dispose();
  });

  test('hay hoja para cada letra y cubren sílabas y palabras', () {
    for (final l in kLetras3d.split('')) {
      expect(File(rutaLetra3d(l)).existsSync(), isTrue, reason: l);
    }
    final libro =
        jsonDecode(
              File('assets/books/silabilandia/niveles.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    for (final nivel
        in (libro['niveles'] as List).cast<Map<String, dynamic>>()) {
      for (final clave in ['silabas', 'palabras']) {
        for (final texto in (nivel[clave] as List).cast<String>()) {
          for (final l in texto.replaceAll(' ', '').split('')) {
            expect(kLetras3d.contains(l), isTrue, reason: '$l en "$texto"');
          }
        }
      }
    }
  });

  test('las hojas están declaradas en la app', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect((await rootBundle.load(rutaLetra3d('ñ'))).lengthInBytes, isPositive);
  });
}
