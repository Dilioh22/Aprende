import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/app_shell.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/domain/board_round.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/board/board_game.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/parents/parents_providers.dart';

import 'track_helper.dart';

/// Con la variable CAPTURAS (una carpeta) guarda una imagen de cada pantalla.
final _capturas = Platform.environment['CAPTURAS'];

void main() {
  late Book book;
  late FakeSpeech speech;
  late int done;
  final shot = GlobalKey();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final font = FontLoader(kAppFontFamily)
      ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
    await font.load();
    final cursive = FontLoader(kCursiveFontFamily)
      ..addFont(rootBundle.load('assets/fonts/PlaywriteMX-Regular.ttf'));
    await cursive.load();
    book = await BookRepository().load('silabilandia');
  });

  setUp(() {
    speech = FakeSpeech();
    done = 0;
  });

  Future<void> pump(
    WidgetTester tester,
    Widget app, {
    Size size = const Size(360, 640),
    double textScale = 1,
    bool still = true,
  }) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: still,
      );
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(RepaintBoundary(key: shot, child: app));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> game(
    WidgetTester tester,
    String word, {
    bool guided = true,
    bool still = true,
    bool instruction = false,
    double textScale = 1,
    Size size = const Size(360, 640),
    LetterStyle style = LetterStyle.lower,
  }) => pump(
    tester,
    size: size,
    still: still,
    textScale: textScale,
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: LetterStyleScope(
        letterStyle: style,
        child: Scaffold(
          body: BoardGame(
            key: ValueKey(word),
            book: book,
            word: word,
            guided: guided,
            sayInstruction: instruction,
            speech: speech,
            onDone: () => done++,
          ),
        ),
      ),
    ),
  );

  Future<void> capture(WidgetTester tester, String name) async {
    if (_capturas == null) return;
    // Deja abrir los dibujos y las hojas de letras.
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 1));
    }
    await tester.pump(const Duration(milliseconds: 16));
    await tester.runAsync(() async {
      final box =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_capturas/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  /// Ficha libre con la [letter].
  Finder tile(String letter) => find
      .byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label == 'Letra $letter' &&
            (w.properties.button ?? false),
      )
      .first;

  Finder slot(int i) => find.byKey(Key('slot-$i'));

  Finder boardWith(String letters) => find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == 'Pizarra: $letters',
  );

  Future<void> drag(WidgetTester tester, String letter, Offset to) async {
    final g = await tester.startGesture(tester.getCenter(tile(letter)));
    final from = tester.getCenter(tile(letter));
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump();
  }

  for (final still in [true, false]) {
    testWidgets(
      'arrastrar cada letra a su casilla forma la palabra '
      '(${still ? 'sin' : 'con'} animación)',
      (tester) async {
        await game(tester, 'pato', still: still);
        expect(speech.spoken, ['pato']);
        // En cualquier orden.
        await drag(tester, 't', tester.getCenter(slot(2)));
        expect(
          boardWith('casilla vacía, casilla vacía, t, casilla vacía'),
          findsOneWidget,
        );
        await drag(tester, 'p', tester.getCenter(slot(0)));
        await drag(tester, 'a', tester.getCenter(slot(1)));
        expect(speech.spoken.last, 'pa');
        expect(done, 0);
        await drag(tester, 'o', tester.getCenter(slot(3)));
        expect(speech.spoken.last, 'to');
        expect(boardWith('p, a, t, o'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 1000));
        expect(speech.spoken, ['pato', 'pa', 'to', 'pato']);
        await tester.pump(const Duration(milliseconds: 1800));
        expect(done, 1);
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('todas las palabras se pueden armar en una pantalla pequeña', (
    tester,
  ) async {
    final words = {
      for (final l in book.niveles) ...l.palabrasConImagen.where(fitsBoard),
    };
    for (final (n, w) in words.indexed) {
      await game(tester, w, guided: false, size: const Size(320, 480));
      for (final (i, l) in w.split('').indexed) {
        await drag(tester, l, tester.getCenter(slot(i)));
      }
      expect(speech.spoken, isNot(contains(kTryAgain)), reason: w);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(done, n + 1, reason: w);
    }
  });

  testWidgets('la ficha va justo debajo del dedo', (tester) async {
    await game(tester, 'pato');
    final piece = tile('t');
    final from = tester.getCenter(piece);
    final g = await tester.startGesture(from);
    for (var i = 1; i <= 5; i++) {
      await g.moveBy(const Offset(6, -30));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(
      (tester.getCenter(piece) - from - const Offset(30, -150)).distance,
      lessThan(1),
    );
    await g.up();
    await tester.pump();
  });

  testWidgets('la ficha vuela sola y encaja justo en su casilla', (
    tester,
  ) async {
    await game(tester, 'mesa', still: false);
    await drag(tester, 'm', tester.getCenter(slot(0)) + const Offset(9, 14));
    await tester.pumpAndSettle();
    final placed = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == 'Letra m',
    );
    expect(
      (tester.getCenter(placed) - tester.getCenter(slot(0))).distance,
      lessThan(2),
    );
  });

  testWidgets('letra equivocada: avisa, vuelve a la mesa y muestra la pista', (
    tester,
  ) async {
    await game(tester, 'casa', guided: false, still: false);
    expect(
      find.descendant(of: slot(0), matching: find.text('c')),
      findsNothing,
    );
    final home = tester.getCenter(tile('s'));
    await drag(tester, 's', tester.getCenter(slot(0)));
    expect(speech.spoken.last, kTryAgain);
    expect(
      find.descendant(of: slot(0), matching: find.text('c')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 60));
    await capture(tester, 'error');
    await tester.pumpAndSettle();
    expect((tester.getCenter(tile('s')) - home).distance, lessThan(1));
    expect(done, 0);
  });

  testWidgets('soltar fuera de la pizarra no es un error', (tester) async {
    await game(tester, 'casa');
    final home = tester.getCenter(tile('s'));
    await drag(tester, 's', home + const Offset(0, -30));
    expect(speech.spoken, ['casa']);
    expect(tester.getCenter(tile('s')), home);
  });

  testWidgets('tocando también se arma, y se dice la instrucción', (
    tester,
  ) async {
    await game(tester, 'oso', instruction: true);
    expect(speech.spoken, [kBuildWord]);
    await tester.pump(const Duration(milliseconds: 1900));
    expect(speech.spoken, [kBuildWord, 'oso']);
    for (final l in 'oso'.split('')) {
      await tester.tap(tile(l));
      await tester.pump();
    }
    expect(boardWith('o, s, o'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    expect(done, 1);
  });

  testWidgets('cerrar a mitad no deja nada corriendo', (tester) async {
    await game(tester, 'sol', still: false, instruction: true);
    await drag(tester, 's', tester.getCenter(slot(0)));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(done, 0);
  });

  testWidgets('cabe todo, sin encimarse, en cualquier pantalla', (
    tester,
  ) async {
    for (final size in const [
      Size(320, 480),
      Size(360, 560),
      Size(412, 820),
      Size(640, 280),
      Size(800, 1200),
      Size(1280, 720),
    ]) {
      for (final word in ['oso', 'cabeza']) {
        await game(tester, word, guided: false, size: size, textScale: 1.4);
        expect(tester.takeException(), isNull);
        final screen = Offset.zero & size;
        final board = tester.getRect(find.byKey(const ValueKey('board')));
        final picture = tester.getRect(find.bySemanticsLabel('Escuchar la palabra'));
        expect(picture.overlaps(board), isFalse, reason: '$size');
        final tiles = [
          for (var i = 0; i < word.length + 2; i++)
            tester.getRect(find.byKey(Key('tile-$i'))),
        ];
        for (final (i, t) in tiles.indexed) {
          expect(screen.contains(t.topLeft), isTrue, reason: '$size $word');
          expect(screen.contains(t.bottomRight), isTrue, reason: '$size $word');
          expect(t.overlaps(board), isFalse, reason: '$size $word');
          expect(t.width, greaterThanOrEqualTo(44), reason: '$size $word');
          expect(
            tiles.skip(i + 1).any(t.overlaps),
            isFalse,
            reason: '$size $word',
          );
        }
        await capture(
          tester,
          'tam_${size.width.toInt()}x${size.height.toInt()}_$word',
        );
      }
    }
  });

  testWidgets('respeta la mayúscula y la cursiva del niño', (tester) async {
    await game(tester, 'niño', style: LetterStyle.upper);
    expect(find.text('Ñ'), findsNWidgets(2)); // Ficha y pista.
    await capture(tester, 'mayuscula');
    await game(tester, 'mapa', style: LetterStyle.cursive);
    await capture(tester, 'cursiva');
  });

  testWidgets('del mapa a la pizarra: una ronda entera y otra vez', (
    tester,
  ) async {
    LevelProgressRow row(String id) => LevelProgressRow(
      playerId: 1,
      bookId: 'silabilandia',
      levelId: id,
      stars: 3,
      bestPoints: 10,
      attempts: 1,
      completedAt: DateTime(2026),
    );
    final player = Player(
      id: 1,
      name: 'Ana',
      avatar: '🦊',
      createdAt: DateTime(2026),
    );
    router.go('/');
    await pump(
      tester,
      ProviderScope(
        overrides: [
          bookProvider.overrideWith((ref, id) => book),
          currentPlayerProvider.overrideWith((ref) => player),
          levelProgressProvider.overrideWith(
            (ref) => Stream.value({
              for (final l in book.niveles.take(6)) l.id: row(l.id),
            }),
          ),
          playerLetterStyleProvider.overrideWith(
            (ref, id) => Stream.value(LetterStyle.lower),
          ),
          speechServiceProvider.overrideWithValue(speech),
        ],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          routerConfig: router,
          builder: appBuilder,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await capture(tester, 'mapa');
    await tester.tap(find.textContaining('Pizarra'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final words = <String>[];
    for (var n = 0; n < 5; n++) {
      final g = tester.widget<BoardGame>(find.byType(BoardGame));
      expect(g.guided, n < 2);
      words.add(g.word);
      await capture(tester, 'ronda_$n');
      for (final (i, l) in g.word.split('').indexed) {
        await drag(tester, l, tester.getCenter(slot(i)));
        if (i == max(1, g.word.length - 2)) await capture(tester, 'medio_$n');
      }
      await capture(tester, 'lista_$n');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
    }
    expect(speech.spoken.last, kCongratulations);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(5));
    for (final w in words) {
      expect(find.text(w), findsOneWidget);
    }
    await capture(tester, 'fin');
    await tester.tap(find.text('Otra vez'));
    await tester.pump();
    expect(find.byType(BoardGame), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
