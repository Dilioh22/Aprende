import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_tile.dart';
import 'package:silabilandia/features/lesson/option_button.dart';

Widget _host(Widget child, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: Center(child: child)),
  ),
);

Color? _bg(WidgetTester tester) {
  final box = tester.widget<Container>(
    find.descendant(
      of: find.byType(OptionButton),
      matching: find.byType(Container),
    ),
  );
  return (box.decoration as BoxDecoration?)?.color;
}

void main() {
  testWidgets('idle usa el color dado', (tester) async {
    await tester.pumpWidget(
      _host(
        OptionButton(
          label: 'ma',
          onTap: () {},
          color: Tokens.optionColors[1],
        ),
      ),
    );
    expect(_bg(tester), Tokens.optionColors[1]);
  });

  testWidgets('used ignora el toque', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        OptionButton(
          label: 'ma',
          onTap: () => taps++,
          state: OptionState.used,
        ),
      ),
    );
    await tester.tap(find.text('ma'));
    await tester.pump();
    expect(taps, 0);
  });

  testWidgets('right cambia a verde', (tester) async {
    await tester.pumpWidget(_host(OptionButton(label: 'ma', onTap: () {})));
    await tester.pumpWidget(
      _host(
        OptionButton(
          label: 'ma',
          onTap: () {},
          state: OptionState.right,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(_bg(tester), Tokens.success);
  });

  testWidgets('wrong muestra rojo', (tester) async {
    await tester.pumpWidget(
      _host(
        OptionButton(
          label: 'ma',
          onTap: () {},
          state: OptionState.wrong,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(_bg(tester), Tokens.danger);
  });

  testWidgets('right muestra ✔ y wrong muestra ✖ (no solo color)', (
    tester,
  ) async {
    await tester.pumpWidget(_host(OptionButton(label: 'ma', onTap: () {})));
    expect(find.text('✔'), findsNothing);
    expect(find.text('✖'), findsNothing);
    await tester.pumpWidget(
      _host(OptionButton(label: 'ma', onTap: () {}, state: OptionState.right)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('✔'), findsOneWidget);
    expect(find.text('✖'), findsNothing);
    await tester.pumpWidget(
      _host(OptionButton(label: 'ma', onTap: () {}, state: OptionState.wrong)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('✖'), findsOneWidget);
    expect(find.text('✔'), findsNothing);
  });

  testWidgets('con reducir movimiento las marcas ✔ y ✖ siguen visibles', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        OptionButton(label: 'ma', onTap: () {}, state: OptionState.right),
        reduce: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('✔'), findsOneWidget);
    await tester.pumpWidget(
      _host(
        OptionButton(label: 'ma', onTap: () {}, state: OptionState.wrong),
        reduce: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('✖'), findsOneWidget);
  });

  test('el color de error no coincide con ningún color de opción', () {
    expect(Tokens.optionColors, isNot(contains(Tokens.danger)));
  });

  testWidgets('hint late y luego termina', (tester) async {
    await tester.pumpWidget(
      _host(
        OptionButton(
          label: 'ma',
          onTap: () {},
          state: OptionState.hint,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    final mid = tester.widget<Transform>(
      find
          .descendant(
            of: find.byType(OptionButton),
            matching: find.byType(Transform),
          )
          .last,
    );
    expect(mid.transform.getMaxScaleOnAxis(), greaterThan(1.0));
    await tester.pump(const Duration(milliseconds: 2200));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('con reducir movimiento no hay animación pero hay color', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        OptionButton(label: 'ma', onTap: () {}, state: OptionState.wrong),
        reduce: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(_bg(tester), Tokens.danger);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('el botón es compacto: mide lo que su texto, no el ancho de la fila', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 360,
              child: Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final l in ['ma', 'me', 'mi', 'mo'])
                    OptionButton(label: l, fontSize: 16, onTap: () {}),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final rects = [
      for (final l in ['ma', 'me', 'mi', 'mo'])
        tester.getRect(find.widgetWithText(OptionButton, l)),
    ];
    expect({for (final r in rects) r.top}, hasLength(1), reason: 'una fila');
    for (final r in rects) {
      expect(r.width, lessThan(140));
      expect(r.width, greaterThanOrEqualTo(Tokens.minTouch));
      expect(r.height, greaterThanOrEqualTo(Tokens.minTouch));
    }

    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 360,
          child: Column(
            children: [OptionButton(label: 'Seguir ▶', onTap: () {})],
          ),
        ),
      ),
    );
    final single = tester.getSize(find.byType(OptionButton));
    expect(single.width, lessThan(360));
    expect(single.width, greaterThanOrEqualTo(Tokens.minTouch));
  });

  testWidgets('una etiqueta larga sigue sin desbordar', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 360,
          child: Wrap(
            children: [
              OptionButton(label: 'mariposa', fontSize: 36, onTap: () {}),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final b = find.byType(OptionButton);
    expect(tester.getSize(b).width, lessThanOrEqualTo(360));
    final text = tester.getSize(find.text('mariposa'));
    expect(text.height, lessThan(36 * 1.6), reason: 'una sola línea');
  });

  testWidgets('semántica: label y botón', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(OptionButton(label: 'ma', onTap: () {})));
    expect(
      tester.getSemantics(find.bySemanticsLabel('ma')),
      matchesSemantics(
        label: 'ma',
        isButton: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('el texto queda en el medio del botón', (tester) async {
    for (final label in ['1', 'Escuchar']) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: OptionButton(label: label, fontSize: 20, onTap: () {}),
          ),
        ),
      );
      final button = tester.getRect(find.byType(AppTile));
      final text = tester.getRect(find.text(label));
      expect(text.center.dy, closeTo(button.center.dy, 1), reason: label);
      expect(text.center.dx, closeTo(button.center.dx, 1), reason: label);
    }
  });
}
