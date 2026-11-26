import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';

BoxDecoration _deco(WidgetTester t) {
  final box = t.widget<DecoratedBox>(
    find.descendant(
      of: find.byType(AppCard),
      matching: find.byType(DecoratedBox),
    ),
  );
  return box.decoration as BoxDecoration;
}

Future<void> _pump(WidgetTester t, Widget card) => t.pumpWidget(
  MaterialApp(home: Scaffold(body: Center(child: card))),
);

void main() {
  testWidgets('es una tarjeta blanca con radiusL y sombra de token', (t) async {
    await _pump(t, const AppCard(child: Text('hola')));
    final d = _deco(t);
    expect(find.text('hola'), findsOneWidget);
    expect(d.color, Tokens.white);
    expect(d.borderRadius, BorderRadius.circular(Tokens.radiusL));
    expect(d.boxShadow, [Tokens.shadowL]);
    expect(d.border, isNull);
  });

  testWidgets('con borde opcional lo dibuja del color y ancho pedidos', (t) async {
    await _pump(
      t,
      const AppCard(
        borderColor: Tokens.rimAmber,
        child: SizedBox(width: 20, height: 20),
      ),
    );
    final b = _deco(t).border! as Border;
    expect(b.top.color, Tokens.rimAmber);
    expect(b.top.width, 4);
  });

  testWidgets('acepta otra sombra y otro radio', (t) async {
    await _pump(
      t,
      const AppCard(
        shadow: Tokens.shadowCard,
        radius: Tokens.radiusXL,
        child: SizedBox(width: 20, height: 20),
      ),
    );
    final d = _deco(t);
    expect(d.boxShadow, [Tokens.shadowCard]);
    expect(d.borderRadius, BorderRadius.circular(Tokens.radiusXL));
  });
}
