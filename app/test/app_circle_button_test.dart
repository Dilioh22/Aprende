import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';

Widget _app(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('mide al menos el objetivo táctil mínimo', (t) async {
    await t.pumpWidget(_app(AppCircleButton(
      icon: Icons.volume_up_rounded,
      label: 'Escuchar',
      onTap: () {},
    )));
    final s = t.getSize(find.byType(AppCircleButton));
    expect(s.width, greaterThanOrEqualTo(Tokens.minTouch));
    expect(s.height, greaterThanOrEqualTo(Tokens.minTouch));
  });

  testWidgets('expone Semantics de botón con su etiqueta', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(AppCircleButton(
      icon: Icons.map_rounded,
      label: 'Mapa',
      onTap: () {},
    )));
    expect(
      t.getSemantics(find.bySemanticsLabel('Mapa')),
      matchesSemantics(
        label: 'Mapa',
        isButton: true,
        hasTapAction: true,
      ),
    );
    h.dispose();
  });

  testWidgets('al tocar llama a onTap', (t) async {
    var n = 0;
    await t.pumpWidget(_app(AppCircleButton(
      icon: Icons.replay_rounded,
      label: 'Repetir',
      onTap: () => n++,
    )));
    await t.tap(find.byType(AppCircleButton));
    expect(n, 1);
  });

  testWidgets('da retroalimentación de pulsación con InkResponse', (t) async {
    await t.pumpWidget(_app(AppCircleButton(
      icon: Icons.replay_rounded,
      label: 'Repetir',
      onTap: () {},
    )));
    expect(find.byType(InkResponse), findsOneWidget);
    expect(find.byType(Material), findsWidgets);
  });

  testWidgets('con disableAnimations no usa salpicadura animada', (t) async {
    await t.pumpWidget(_app(
      AppCircleButton(icon: Icons.replay_rounded, label: 'R', onTap: () {}),
      disableAnimations: true,
    ));
    final ink = t.widget<InkResponse>(find.byType(InkResponse));
    expect(ink.splashFactory, NoSplash.splashFactory);
  });

  testWidgets('con animaciones usa la salpicadura normal', (t) async {
    await t.pumpWidget(_app(
      AppCircleButton(icon: Icons.replay_rounded, label: 'R', onTap: () {}),
    ));
    final ink = t.widget<InkResponse>(find.byType(InkResponse));
    expect(ink.splashFactory, isNot(NoSplash.splashFactory));
  });

  testWidgets('el icono toma el color de mayor contraste con el fondo', (t) async {
    await t.pumpWidget(_app(AppCircleButton(
      icon: Icons.replay_rounded,
      label: 'Repetir',
      color: Tokens.blueAction,
      onTap: () {},
    )));
    expect(t.widget<Icon>(find.byType(Icon)).color, Tokens.white);
    await t.pumpWidget(_app(AppCircleButton(
      icon: Icons.map_rounded,
      label: 'Mapa',
      color: Tokens.success,
      onTap: () {},
    )));
    expect(t.widget<Icon>(find.byType(Icon)).color, Tokens.ink);
  });
}
