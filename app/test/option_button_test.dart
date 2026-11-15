import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/tokens.dart';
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
}
