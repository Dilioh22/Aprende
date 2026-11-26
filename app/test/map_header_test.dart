import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/features/map/map_header.dart';

void main() {
  final player = Player(
    id: 1,
    name: 'Ana',
    avatar: 'lalo',
    createdAt: DateTime(2026, 11, 15),
  );

  Future<void> pumpHeader(
    WidgetTester tester, {
    required int stars,
    required bool reduce,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: MaterialApp(
        home: Scaffold(
          body: MapHeader(
            player: player,
            levelsDone: 0,
            levelsTotal: 45,
            stars: stars,
            points: 0,
          ),
        ),
      ),
    ),
  );

  // Estrellas = primer Text numérico distinto de los puntos (que valen 0).
  int shown(WidgetTester tester) {
    final texts = find
        .descendant(
          of: find.bySemanticsLabel(RegExp('estrellas')),
          matching: find.byType(Text),
          skipOffstage: false,
        )
        .evaluate()
        .map((e) => (e.widget as Text).data!)
        .where((t) => int.tryParse(t) != null);
    return int.parse(texts.single);
  }

  testWidgets('singular y plural de estrellas en el lector de pantalla', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpHeader(tester, stars: 1, reduce: true);
    expect(find.bySemanticsLabel('1 estrella'), findsOneWidget);
    expect(find.bySemanticsLabel('1 estrellas'), findsNothing);
    await pumpHeader(tester, stars: 2, reduce: true);
    expect(find.bySemanticsLabel('2 estrellas'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('con reducir movimiento el contador cambia al instante', (
    tester,
  ) async {
    await pumpHeader(tester, stars: 0, reduce: true);
    await pumpHeader(tester, stars: 10, reduce: true);
    await tester.pump(const Duration(milliseconds: 16));
    expect(shown(tester), 10);
  });

  testWidgets('el saludo (cambiar de jugador) mide al menos 64 dp de alto', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpHeader(tester, stars: 0, reduce: true);
    final target = find.bySemanticsLabel(RegExp('^Cambiar de jugador'));
    expect(target, findsOneWidget);
    final node = tester.getSemantics(target);
    expect(node.rect.height, greaterThanOrEqualTo(64));
    // La zona que recibe el toque es la misma.
    final tap = find.ancestor(
      of: find.text('¡Hola, Ana!'),
      matching: find.byType(GestureDetector),
    );
    expect(tester.getSize(tap.first).height, greaterThanOrEqualTo(64));
    handle.dispose();
  });

  testWidgets('sin reducir movimiento el contador rueda (control)', (
    tester,
  ) async {
    await pumpHeader(tester, stars: 0, reduce: false);
    await pumpHeader(tester, stars: 10, reduce: false);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 300));
    final mid = shown(tester);
    expect(mid, greaterThan(0));
    expect(mid, lessThan(10));
    await tester.pump(const Duration(milliseconds: 600));
    expect(shown(tester), 10);
  });
}
