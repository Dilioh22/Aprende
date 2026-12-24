import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/scoring.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/result_view.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

void main() {
  late Book book;
  const result = LevelResult(stars: 3, points: 90, mistakes: 0);

  Level fixture(List<String> conImagen) => Level(
    orden: 99,
    id: 'x',
    mundo: 1,
    etiqueta: 'X',
    silabas: const ['xa'],
    palabras: const ['xa'],
    palabrasConImagen: conImagen,
    frases: const [],
    color: 0xFF3A86FF,
  );

  Future<void> load(WidgetTester tester) async {
    book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
  }

  Widget view({
    Level? level,
    bool hasNext = true,
    int tick = 0,
    bool reduce = false,
    LevelResult? res,
    LevelClosing closing = LevelClosing.none,
  }) {
    final lvl = level ?? book.niveles.firstWhere((l) => l.id == 'v');
    Widget w = Scaffold(
      body: ResultView(
        key: const ValueKey('rv'),
        book: book,
        level: lvl,
        result: res ?? result,
        hasNext: hasNext,
        closing: closing,
        // `tick` solo fuerza una reconstrucción con otros callbacks.
        onMap: () => tick,
        onRepeat: () {},
        onNext: () {},
      ),
    );
    if (reduce) {
      w = MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: w,
      );
    }
    return MaterialApp(home: w);
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  Finder jpg() => find.byWidgetPredicate(
    (w) =>
        w is Image &&
        w.image is AssetImage &&
        (w.image as AssetImage).assetName.endsWith('anillo.webp'),
  );

  testWidgets('muestra el dibujo del nivel en 3D como sticker', (tester) async {
    await load(tester);
    await tester.pumpWidget(view());
    await tester.pump(const Duration(milliseconds: 100));
    expect(jpg(), findsOneWidget);
    expect(find.text('¡Ganaste un sticker!'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('la semántica dice 1 estrella (singular)', (tester) async {
    await load(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      view(res: const LevelResult(stars: 1, points: 30, mistakes: 4)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('1 estrella'), findsOneWidget);
    expect(find.bySemanticsLabel('1 estrellas'), findsNothing);
    await unmount(tester);
    handle.dispose();
  });

  testWidgets('un nivel sin ninguna imagen utilizable no muestra el sticker y '
      'no falla', (tester) async {
    await load(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(view(level: fixture(['noexiste', 'tampoco'])));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(WordImage), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('3 estrellas'), findsOneWidget);
    expect(find.bySemanticsLabel('Repetir'), findsOneWidget);
    expect(find.bySemanticsLabel('Mapa'), findsOneWidget);
    expect(find.bySemanticsLabel('Siguiente'), findsOneWidget);

    await tester.pumpWidget(view(level: fixture(const [])));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(WordImage), findsNothing);
    expect(tester.takeException(), isNull);
    await unmount(tester);
    handle.dispose();
  });

  testWidgets('el confeti sale una sola vez', (tester) async {
    await load(tester);
    await tester.pumpWidget(view());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('⭐'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('⭐'), findsNothing);

    // Reconstrucción con el mismo estado: no hay una segunda ráfaga.
    await tester.pumpWidget(view(tick: 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('⭐'), findsNothing);
    await unmount(tester);
  });

  testWidgets('con reducir movimiento no hay confeti', (tester) async {
    await load(tester);
    await tester.pumpWidget(view(reduce: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('⭐'), findsNothing);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('no se desborda en 360x640 y los botones son alcanzables', (
    tester,
  ) async {
    await load(tester);
    final handle = tester.ensureSemantics();
    tester.view
      ..physicalSize = const Size(720, 1280)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(view());
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    for (final label in ['Repetir', 'Mapa', 'Siguiente']) {
      final f = find.bySemanticsLabel(label);
      expect(f, findsOneWidget);
      await tester.ensureVisible(f);
      final size = tester.getSize(f);
      expect(size.width, greaterThanOrEqualTo(64), reason: label);
      expect(size.height, greaterThanOrEqualTo(64), reason: label);
    }
    expect(tester.takeException(), isNull);
    await unmount(tester);
    handle.dispose();
  });

  testWidgets('sin siguiente nivel no hay botón Siguiente', (tester) async {
    await load(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(view(hasNext: false));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Repetir'), findsOneWidget);
    expect(find.bySemanticsLabel('Mapa'), findsOneWidget);
    expect(find.bySemanticsLabel('Siguiente'), findsNothing);
    await unmount(tester);
    handle.dispose();
  });

  for (final stars in [1, 2, 3]) {
    testWidgets('con $stars estrella(s) muestra su mensaje propio', (
      tester,
    ) async {
      await load(tester);
      await tester.pumpWidget(
        view(res: LevelResult(stars: stars, points: 10, mistakes: 0)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(resultMessage(stars)), findsOneWidget);
      await unmount(tester);
    });
  }

  testWidgets('el botón Siguiente dice Siguiente y no es rojo', (tester) async {
    await load(tester);
    await tester.pumpWidget(view());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Siguiente ▶'), findsOneWidget);
    final bg = tester
        .widgetList<Container>(
          find.ancestor(
            of: find.text('Siguiente ▶'),
            matching: find.byType(Container),
          ),
        )
        .map((c) => (c.decoration as BoxDecoration?)?.color)
        .whereType<Color>();
    expect(bg, isNotEmpty);
    expect(bg, isNot(contains(Tokens.danger)));
    await unmount(tester);
  });

  testWidgets('al cerrar un mundo o el libro lo celebra', (tester) async {
    await load(tester);
    await tester.pumpWidget(view(closing: LevelClosing.world));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('¡Terminaste este mundo!'), findsOneWidget);
    await tester.pumpWidget(
      view(hasNext: false, closing: LevelClosing.book),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('¡Terminaste el libro!'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('sin cierre no hay mensaje de cierre', (tester) async {
    await load(tester);
    await tester.pumpWidget(view());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Terminaste'), findsNothing);
    await unmount(tester);
  });
}
