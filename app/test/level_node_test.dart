import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_status.dart';
import 'package:silabilandia/features/map/level_node.dart';

const _anillo = 'assets/books/silabilandia/imagenes/anillo.jpg';

Level lv(String etiqueta) => Level(
      orden: 1,
      id: 'v',
      mundo: 1,
      etiqueta: etiqueta,
      silabas: const ['a'],
      palabras: const [],
      palabrasConImagen: const [],
      frases: const [],
      color: 0xFF2E7D32,
    );

void main() {
  Future<void> pumpNode(
    WidgetTester tester, {
    String etiqueta = 'v',
    LevelStatus status = LevelStatus.completed,
    int stars = 3,
    String? imagePath = _anillo,
    VoidCallback? onOpen,
    VoidCallback? onLockedTap,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: LevelNode(
              level: lv(etiqueta),
              status: status,
              stars: stars,
              imagePath: imagePath,
              onOpen: onOpen ?? () {},
              onLockedTap: onLockedTap ?? () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  BoxDecoration circleDecoration(WidgetTester tester) => tester
      .widget<Container>(find.byKey(const ValueKey('level-circle')))
      .decoration! as BoxDecoration;

  testWidgets('con imagePath muestra la imagen y la etiqueta en píldora', (
    tester,
  ) async {
    await pumpNode(tester, status: LevelStatus.current, stars: 0);

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, _anillo);
    expect(image.fit, BoxFit.cover);

    final pill = find.byKey(const ValueKey('level-pill'));
    expect(pill, findsOneWidget);
    expect(find.descendant(of: pill, matching: find.text('v')), findsOneWidget);
    final deco = tester.widget<Container>(pill).decoration! as BoxDecoration;
    expect(deco.color, const Color(0xFF2E7D32));
    expect((deco.border! as Border).top.color, Colors.white);
    expect((deco.border! as Border).top.width, 3);
    // Borde del círculo: 6 con el color del nivel.
    final border = circleDecoration(tester).border! as Border;
    expect(border.top.width, 6);
    expect(border.top.color, const Color(0xFF2E7D32));
    expect(tester.getSize(find.byKey(const ValueKey('level-circle'))),
        const Size(96, 96));
    // La píldora solapa la parte inferior del círculo.
    expect(
      tester.getRect(pill).top,
      lessThan(
        tester.getRect(find.byKey(const ValueKey('level-circle'))).bottom,
      ),
    );
    await unmount(tester);
  });

  testWidgets('sin imagePath muestra la etiqueta como texto', (tester) async {
    await pumpNode(tester, status: LevelStatus.current, imagePath: null);

    expect(find.byType(Image), findsNothing);
    expect(find.byKey(const ValueKey('level-pill')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('level-circle')),
        matching: find.text('v'),
      ),
      findsOneWidget,
    );
    await unmount(tester);
  });

  testWidgets('bloqueado muestra candado y no abre', (tester) async {
    var opened = 0;
    var lockedTaps = 0;
    await pumpNode(
      tester,
      status: LevelStatus.locked,
      stars: 0,
      onOpen: () => opened++,
      onLockedTap: () => lockedTaps++,
    );

    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    expect(
      (circleDecoration(tester).border! as Border).top.color,
      const Color(0xFFB8B8B8),
    );
    expect(find.bySemanticsLabel('Nivel v, bloqueado'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('level-circle')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(opened, 0);
    expect(lockedTaps, 1);
    await unmount(tester);
  });

  testWidgets('la semántica dice 1 estrella (singular) o 2 estrellas', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpNode(tester, stars: 1);
    expect(
      find.bySemanticsLabel('Nivel v, 1 estrella, toca para repetir'),
      findsOneWidget,
    );
    await unmount(tester);
    await pumpNode(tester, stars: 2);
    expect(
      find.bySemanticsLabel('Nivel v, 2 estrellas, toca para repetir'),
      findsOneWidget,
    );
    await unmount(tester);
    handle.dispose();
  });

  testWidgets('completado muestra estrellas y aro dorado', (tester) async {
    var opened = 0;
    await pumpNode(tester, stars: 2, onOpen: () => opened++);

    final stars = tester
        .widgetList<Icon>(find.byIcon(Icons.star_rounded))
        .toList();
    expect(stars, hasLength(3));
    final filled = stars.where((s) => s.color!.a == 1.0).length;
    expect(filled, 2);
    expect(
      (circleDecoration(tester).border! as Border).top.color,
      const Color(0xFFFFC107),
    );
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    await tester.tap(find.byKey(const ValueKey('level-circle')));
    expect(opened, 1);
    await unmount(tester);
  });

  for (final bogus in [
    'assets/books/silabilandia/imagenes/no_existe.jpg',
    'assets/books/silabilandia/imagenes/no_existe.svg',
  ]) {
    testWidgets(
      'una imagen que no existe cae a la etiqueta sin lanzar excepciones '
      '($bogus)',
      (tester) async {
        await pumpNode(
          tester,
          status: LevelStatus.current,
          imagePath: bogus,
        );
        // Deja resolver la carga fallida del asset.
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 20));
        }

        expect(tester.takeException(), isNull);
        final circle = find.byKey(const ValueKey('level-circle'));
        final label = find.descendant(of: circle, matching: find.text('v'));
        expect(label, findsOneWidget);
        expect(
          tester.widget<Text>(label).style!.fontWeight,
          FontWeight.bold,
        );
        expect(find.descendant(of: circle, matching: find.byType(Icon)),
            findsNothing);
        expect(find.byType(ErrorWidget), findsNothing);
        await unmount(tester);
      },
    );
  }

  testWidgets('sin imagePath una etiqueta larga no desborda el círculo', (
    tester,
  ) async {
    await pumpNode(
      tester,
      etiqueta: 'a e i o u',
      status: LevelStatus.current,
      imagePath: null,
    );

    final circle = tester.getRect(find.byKey(const ValueKey('level-circle')));
    final text = tester.getRect(find.text('a e i o u'));
    expect(text.width, lessThanOrEqualTo(circle.width));
    expect(circle.contains(text.topLeft), isTrue);
    expect(circle.contains(text.bottomRight), isTrue);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('una etiqueta larga no desborda la píldora ni el nodo', (
    tester,
  ) async {
    await pumpNode(tester, etiqueta: 'a e i o u', status: LevelStatus.current);

    final pill = tester.getRect(find.byKey(const ValueKey('level-pill')));
    expect(pill.width, lessThanOrEqualTo(LevelNode.width));
    final text = tester.getRect(find.text('a e i o u'));
    expect(text.width, lessThanOrEqualTo(pill.width));
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });
}
