import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';

void main() {
  testWidgets('muestra el respaldo cuando no hay archivo Rive', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(home: LaloMascot(mood: LaloMood.happy)),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text(LaloMood.happy.emoji), findsOneWidget);
    expect(find.bySemanticsLabel('Lalo, la mascota'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('cambia de estado de ánimo', (tester) async {
    Widget app(LaloMood m) => MaterialApp(home: LaloMascot(mood: m));

    await tester.pumpWidget(app(LaloMood.idle));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(app(LaloMood.sad));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text(LaloMood.sad.emoji), findsOneWidget);
  });

  test('valores Rive son únicos', () {
    final values = LaloMood.values.map((m) => m.riveValue).toSet();
    expect(values, hasLength(LaloMood.values.length));
  });
}
