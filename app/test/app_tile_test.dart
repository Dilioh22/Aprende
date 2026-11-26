import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_tile.dart';

Future<void> _pump(WidgetTester t, Widget w) =>
    t.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: w))));

BoxDecoration _deco(WidgetTester t) {
  final c = t.widget<AnimatedContainer>(find.byType(AnimatedContainer));
  return c.decoration! as BoxDecoration;
}

void main() {
  testWidgets('mide al menos el objetivo táctil mínimo aunque su contenido sea chico', (t) async {
    await _pump(t, const AppTile(color: Tokens.white, child: Text('a')));
    final s = t.getSize(find.byType(AppTile));
    expect(s.width, greaterThanOrEqualTo(Tokens.minTouch));
    expect(s.height, greaterThanOrEqualTo(Tokens.minTouch));
  });

  testWidgets('dibuja color, radiusM y sombra de token', (t) async {
    await _pump(t, const AppTile(color: Tokens.syllableBlue, child: Text('a')));
    final d = _deco(t);
    expect(d.color, Tokens.syllableBlue);
    expect(d.borderRadius, BorderRadius.circular(Tokens.radiusM));
    expect(d.boxShadow, [Tokens.shadowL]);
    expect(d.border, isNull);
  });

  testWidgets('con borde lo dibuja del color pedido', (t) async {
    await _pump(
      t,
      const AppTile(
        color: Tokens.white,
        borderColor: Tokens.success,
        child: Text('a'),
      ),
    );
    expect((_deco(t).border! as Border).top.color, Tokens.success);
  });

  testWidgets('con tamaño fijo lo respeta', (t) async {
    await _pump(
      t,
      const AppTile(color: Tokens.white, width: 120, height: 100, child: Text('a')),
    );
    expect(t.getSize(find.byType(AppTile)), const Size(120, 100));
  });
}
