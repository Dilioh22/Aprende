// Juegos, Crear, Trazar y áreas de punta a punta, con las rutas reales, en un
// teléfono chico (360 x 568) y con la fuente real. Con CAPTURAS=<carpeta>
// guarda además una imagen de cada pantalla.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/domain/games/areas.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/features/areas/areas_screen.dart';
import 'package:silabilandia/features/create/create_screen.dart';
import 'package:silabilandia/features/games/emotion_views.dart';
import 'package:silabilandia/features/games/first_letter_view.dart';
import 'package:silabilandia/features/games/game_screen.dart';
import 'package:silabilandia/features/games/games_screen.dart';
import 'package:silabilandia/features/games/logic_views.dart';
import 'package:silabilandia/features/games/memory_game_view.dart';
import 'package:silabilandia/features/games/puzzle_view.dart';
import 'package:silabilandia/features/home/subjects_screen.dart';
import 'package:silabilandia/features/lesson/result_view.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';
import 'package:silabilandia/features/trace_free/trace_screen.dart';

class FakeSpeech implements SpeechService {
  final List<String> spoken = [];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

final String? _shots = Platform.environment['CAPTURAS'];

void main() {
  late AppDatabase db;
  late FakeSpeech speech;
  final root = GlobalKey();

  setUpAll(() async {
    final loader = FontLoader(kAppFontFamily)
      ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
    await loader.load();
    final cursive = FontLoader(kCursiveFontFamily)
      ..addFont(rootBundle.load('assets/fonts/PlaywriteMX-Regular.ttf'));
    await cursive.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    speech = FakeSpeech();
  });
  tearDown(() => db.close());

  Future<void> pumps(WidgetTester tester, [int times = 6]) async {
    for (var i = 0; i < times; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(
    WidgetTester tester,
    String name, {
    int frames = 25,
  }) async {
    if (_shots == null) return;
    await pumps(tester, frames);
    await tester.runAsync(() async {
      final box =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_shots/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<int> playerId(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        final all = await db.select(db.players).get();
        if (all.isNotEmpty) return all.first.id;
        return db
            .into(db.players)
            .insert(PlayersCompanion.insert(name: 'Lía', avatar: 'lalo'));
      }))!;

  Future<void> open(
    WidgetTester tester,
    String route, {
    Size size = const Size(360, 568),
    double textScale = 1,
    Object? extra,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await playerId(tester);
    router.go(route, extra: extra);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          speechServiceProvider.overrideWithValue(speech),
        ],
        child: RepaintBoundary(
          key: root,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
          ),
        ),
      ),
    );
    await pumps(tester, 10);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final f = find.byKey(ValueKey(key));
    // Las listas largas solo crean lo que se ve.
    if (f.evaluate().isEmpty) {
      final list = tester
          .state<ScrollableState>(find.byType(Scrollable).last)
          .position;
      for (
        var at = 0.0;
        f.evaluate().isEmpty && at < list.maxScrollExtent + 80;
        at += 80
      ) {
        list.jumpTo(at.clamp(0, list.maxScrollExtent));
        await tester.pump();
      }
    }
    await tester.ensureVisible(f);
    // Mientras la lista se mueve, no recibe toques.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(f);
    await tester.pump(const Duration(milliseconds: 50));
  }

  T? view<T extends Widget>(WidgetTester tester) =>
      tester.widgetList<T>(find.byType(T)).firstOrNull;

  /// Arrastra cada pieza a su hueco, como un niño.
  Future<void> solvePuzzle(WidgetTester tester, PuzzleView v) async {
    final area = tester.getRect(find.byType(PuzzleView));
    final a = v.activity;
    // El tablero ocupa lo de arriba: se arrastra al centro de cada celda.
    final side = [
      area.width - 16,
      area.height * .6,
    ].reduce((x, y) => x < y ? x : y);
    final left = area.left + (area.width - side) / 2 + 10;
    final top = area.top + 8 + 10;
    for (final i in a.order) {
      final to = Offset(
        left + (i % a.columns + .5) * (side - 20) / a.columns,
        top + (i ~/ a.columns + .5) * (side - 20) / a.rows,
      );
      final from = tester.getCenter(find.byKey(ValueKey('piece-$i')));
      final g = await tester.startGesture(from);
      await tester.pump();
      for (var k = 1; k <= 4; k++) {
        await g.moveTo(Offset.lerp(from, to, k / 4)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester.state<PuzzleViewState>(find.byType(PuzzleView)).placed,
        contains(i),
      );
    }
  }

  /// Resuelve el ejercicio que se ve.
  Future<void> solve(WidgetTester tester) async {
    if (view<MemoryGameView>(tester) case final v?) {
      final cards = v.activity.cards;
      for (final pair in {for (final c in cards) c.pair}) {
        for (final (i, c) in cards.indexed) {
          if (c.pair == pair) await tapKey(tester, 'card-$i');
        }
        if (pair == cards[2].pair) {
          await shot(tester, '04-${cards.length}-${cards[0].face.runtimeType}');
        }
      }
    } else if (view<PuzzleView>(tester) case final v?) {
      await solvePuzzle(tester, v);
    } else if (view<SeriesView>(tester) case final v?) {
      await tapKey(
        tester,
        'pick-${v.activity.options.indexOf(v.activity.answer)}',
      );
    } else if (view<ShadowView>(tester) case final v?) {
      await tapKey(
        tester,
        'pick-${v.activity.options.indexOf(v.activity.item)}',
      );
    } else if (view<OddView>(tester) case final v?) {
      await tapKey(tester, 'pick-${v.activity.odd}');
    } else if (view<SortView>(tester) case final v?) {
      for (final (i, item) in v.activity.items.indexed) {
        // Unas arrastrando y otras tocando la canasta.
        if (i.isEven) {
          final from = tester.getCenter(find.byKey(ValueKey('sort-item-$i')));
          final to = tester.getCenter(find.byKey(ValueKey('bin-${item.bin}')));
          await tester.dragFrom(from, to - from);
          await tester.pump(const Duration(milliseconds: 50));
        } else {
          await tapKey(tester, 'bin-${item.bin}');
        }
        if (i == 3) await shot(tester, '04-x-${v.activity.by.name}');
      }
    } else if (view<FirstLetterView>(tester) case final v?) {
      await tapKey(
        tester,
        'pick-${v.activity.options.indexOf(v.activity.word.letter)}',
      );
      // Antes de que pase al siguiente.
      await shot(tester, '04-bien-${v.activity.word.word}', frames: 9);
    } else if (view<MeetEmotionView>(tester) != null) {
      await tapKey(tester, 'meet');
    } else if (view<PickEmotionView>(tester) case final v?) {
      await tapKey(
        tester,
        'pick-${v.activity.options.indexOf(v.activity.target)}',
      );
    } else if (view<SituationView>(tester) case final v?) {
      await tapKey(
        tester,
        'pick-${v.activity.options.indexWhere(v.activity.situation.feels.contains)}',
      );
    } else {
      fail('no hay ejercicio');
    }
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  }

  Future<void> play(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      if (find.byType(ResultView).evaluate().isNotEmpty) return;
      await solve(tester);
    }
    fail('el juego no terminó');
  }

  Future<Map<String, int>> saved(WidgetTester tester) async => {
    for (final r in (await tester.runAsync(
      () => db.select(db.levelProgress).get(),
    ))!)
      '${r.bookId}/${r.levelId}': r.stars,
  };

  Future<List<Work>> works(WidgetTester tester) async {
    final id = await playerId(tester);
    final row = await tester.runAsync(
      () => (db.select(
        db.appPrefs,
      )..where((t) => t.key.equals('obras.$id'))).getSingleOrNull(),
    );
    return Work.parse(row?.value);
  }

  testWidgets('del inicio a Juegos y a cada juego, y de vuelta', (
    tester,
  ) async {
    await open(tester, '/inicio');
    await shot(tester, '01-inicio');
    await tester.ensureVisible(find.text(kGames));
    await tester.pump();
    await tester.tap(find.text(kGames));
    await pumps(tester);
    expect(find.byType(GamesScreen), findsOneWidget);
    expect(speech.spoken.last, kChooseGame);
    await shot(tester, '02-juegos');
    for (final g in Game.values) {
      await tester.ensureVisible(find.text(g.title));
      await tester.pump();
      await tester.tap(find.text(g.title));
      await pumps(tester);
      expect(find.byType(GameLevelsScreen), findsOneWidget);
      await shot(tester, '03-${g.name}');
      expect(tester.takeException(), isNull, reason: g.name);
      await tester.tap(find.bySemanticsLabel('Volver'));
      await pumps(tester);
    }
    await tester.tap(find.bySemanticsLabel('Volver'));
    await pumps(tester);
    expect(find.byType(SubjectsScreen), findsOneWidget);
    await close(tester);
  });

  for (final game in Game.values) {
    testWidgets('${game.title}: todos los niveles se juegan y se guardan', (
      tester,
    ) async {
      for (final level in gameLevelsOf(game)) {
        await open(tester, '/juego/${level.id}');
        expect(find.byType(GameScreen), findsOneWidget);
        await shot(tester, '04-${level.id}');
        await play(tester);
        await pumps(tester);
        expect(
          (await saved(tester))['$gamesBookId/${level.id}'],
          3,
          reason: level.id,
        );
        expect(tester.takeException(), isNull, reason: level.id);
        await close(tester);
      }
    });
  }

  testWidgets('memoria: destapar dos distintas las vuelve a tapar', (
    tester,
  ) async {
    await open(tester, '/juego/mem-dibujos-3');
    final cards = view<MemoryGameView>(tester)!.activity.cards;
    final other = cards.indexWhere((c) => c.pair != cards[0].pair);
    await tapKey(tester, 'card-0');
    await tapKey(tester, 'card-$other');
    expect(find.bySemanticsLabel(RegExp(', tapada')), findsNWidgets(4));
    await tester.pump(const Duration(seconds: 3));
    expect(find.bySemanticsLabel(RegExp(', tapada')), findsNWidgets(6));
    await close(tester);
  });

  testWidgets('rompecabezas: fuera de lugar la pieza vuelve a la bandeja', (
    tester,
  ) async {
    await open(tester, '/juego/rompe-4');
    final piece = find.byKey(const ValueKey('piece-0'));
    final from = tester.getCenter(piece);
    await tester.dragFrom(from, const Offset(20, -20));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getCenter(piece), offsetMoreOrLessEquals(from, epsilon: 1));
    expect(
      tester.state<PuzzleViewState>(find.byType(PuzzleView)).placed,
      isEmpty,
    );
    await close(tester);
  });

  testWidgets('lógica: fallar quita estrellas; emociones no', (tester) async {
    Future<void> fail(int right) async {
      for (var i = 0; i < 3; i++) {
        await tapKey(tester, 'pick-${right == 0 ? 1 : 0}');
        await tester.pump(const Duration(milliseconds: 600));
      }
    }

    await open(tester, '/juego/intruso-1');
    await fail(view<OddView>(tester)!.activity.odd);
    await play(tester);
    await pumps(tester);
    await close(tester);

    await open(tester, '/juego/emo-tocar-2');
    final v = view<PickEmotionView>(tester)!.activity;
    await fail(v.options.indexOf(v.target));
    await play(tester);
    await pumps(tester);
    await close(tester);
    final stars = await saved(tester);
    expect(stars['$gamesBookId/intruso-1'], 2);
    expect(stars['$gamesBookId/emo-tocar-2'], 3);
  });

  testWidgets('situaciones: vale cualquier cara con sentido', (tester) async {
    await open(tester, '/juego/emo-pasa-1');
    final a = view<SituationView>(tester)!.activity;
    final wrong = a.options.indexWhere((e) => !a.situation.feels.contains(e));
    await tapKey(tester, 'pick-$wrong');
    expect(speech.spoken.last, isNot(kFeelsLikeThat));
    await tester.pump(const Duration(seconds: 1));
    await tapKey(
      tester,
      'pick-${a.options.lastIndexWhere(a.situation.feels.contains)}',
    );
    expect(speech.spoken.last, kFeelsLikeThat);
    await close(tester);
  });

  testWidgets('trazar: se copia, se colorea la hoja y queda la estrella', (
    tester,
  ) async {
    await open(tester, '/trazar', size: const Size(360, 720));
    await shot(tester, '05-trazar-letras');
    await tester.tap(find.bySemanticsLabel('Números'));
    await pumps(tester);
    await shot(tester, '05-trazar-numeros');
    await tapKey(tester, 'trazar-4');
    await pumps(tester);
    expect(speech.spoken, contains('cuatro'));

    final canvas = find.byKey(const Key('trace-canvas'));
    await tester.ensureVisible(canvas);
    await tester.pump();
    TracePainter painter() =>
        tester.widget<CustomPaint>(canvas).painter! as TracePainter;
    var first = true;
    while (painter().guide != null) {
      final origin = tester.getTopLeft(canvas);
      final path = painter().guide!;
      final g = await tester.startGesture(origin + path.first);
      for (final p in path.skip(1)) {
        await g.moveTo(origin + p);
      }
      await g.up();
      await tester.pump();
      if (first) await shot(tester, '06-trazar-4-a-medias');
      first = false;
    }
    await tester.ensureVisible(find.text('✔ Listo'));
    await tester.tap(find.text('✔ Listo'));
    await tester.pump(const Duration(seconds: 2));
    await pumps(tester);
    expect((await saved(tester))['$traceBookId/4'], 3);
    await shot(tester, '06-trazar-4-hecho');
    await tester.ensureVisible(find.text('Siguiente ▶'));
    await tester.tap(find.text('Siguiente ▶'));
    await pumps(tester);
    expect(tester.widget<TraceScreen>(find.byType(TraceScreen)).symbol, '5');
    await close(tester);
  });

  testWidgets('todas las letras y números tienen guía para trazar', (
    tester,
  ) async {
    for (final s in [...kTraceLetters, ...kTraceNumbers]) {
      await open(tester, '/trazar/${Uri.encodeComponent(s)}');
      final p =
          tester
                  .widget<CustomPaint>(find.byKey(const Key('trace-canvas')))
                  .painter!
              as TracePainter;
      expect(p.guide, isNotNull, reason: s);
      expect(tester.takeException(), isNull, reason: s);
      if (s == 'a') await shot(tester, '06-trazar-a');
      await close(tester);
    }
  });

  testWidgets('mi escena: poner, mover, agrandar, guardar y seguirla', (
    tester,
  ) async {
    await open(tester, '/crear', size: const Size(360, 720));
    await shot(tester, '07-crear');
    await tester.tap(find.text(kScene));
    await pumps(tester);
    await tapKey(tester, 'fondo-1');
    await tapKey(tester, 'poner-f:v');
    expect(speech.spoken.last, 'oso');
    await tapKey(tester, 'poner-f:es');
    await tapKey(tester, 'poner-f:an');
    await pumps(tester);
    await tester.drag(
      find.byKey(const ValueKey('cosa-0')),
      const Offset(30, -60),
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Más grande'));
    await tester.pump();
    await shot(tester, '08-escena');
    await tester.tap(find.bySemanticsLabel('Guardar'));
    await pumps(tester);
    expect(speech.spoken.last, kSaved);
    var all = await works(tester);
    final scene = all.single as SceneWork;
    expect(scene.background, 1);
    expect(scene.stickers, hasLength(3));
    expect(scene.stickers[0].scale, 1.25);
    expect(scene.stickers[0].y, lessThan(.5));

    // Volver, abrirla desde Mis obras y quitarle algo: es la misma obra.
    await tester.tap(find.bySemanticsLabel('Volver'));
    await pumps(tester);
    await tester.ensureVisible(find.text(kWorks));
    await tester.tap(find.text(kWorks));
    await pumps(tester);
    expect(find.byType(WorksScreen), findsOneWidget);
    await shot(tester, '09-obras');
    await tapKey(tester, 'obra-${scene.id}');
    await pumps(tester);
    await tester.tap(find.byKey(const ValueKey('cosa-1')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.bySemanticsLabel('Quitar'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Volver'));
    await pumps(tester);
    await tester.tap(find.text('Guardar'));
    await pumps(tester);
    all = await works(tester);
    expect((all.single as SceneWork).stickers, hasLength(2));

    // Borrarla pide confirmación.
    await tester.tap(find.byTooltip('Borrar Escena: Playa'));
    await pumps(tester);
    await tester.tap(find.text('Borrar'));
    await pumps(tester);
    expect(await works(tester), isEmpty);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('dibujo libre: pinta, deshace y guarda', (tester) async {
    await open(tester, '/crear/dibujo');
    final sheet = tester.getRect(find.byKey(const ValueKey('hoja')));
    Future<void> line(List<(double, double)> points) async {
      Offset at((double, double) p) =>
          sheet.topLeft + Offset(p.$1 * sheet.width, p.$2 * sheet.height);
      final g = await tester.startGesture(at(points.first));
      for (final p in points.skip(1)) {
        await g.moveTo(at(p));
      }
      await g.up();
      await tester.pump();
    }

    await line([
      (.1, .6),
      (.2, .35),
      (.35, .22),
      (.5, .18),
      (.65, .22),
      (.9, .6),
    ]);
    await tapKey(tester, 'color-3');
    await line([(.05, .75), (.95, .75)]);
    await tapKey(tester, 'color-0');
    await line([(.5, .5)]);
    await shot(tester, '10-dibujo');
    await tester.tap(find.bySemanticsLabel('Deshacer'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Guardar'));
    await pumps(tester);
    final w = (await works(tester)).single as DrawingWork;
    expect(w.lines.map((l) => l.color), [DrawnLine.rainbow, 3]);
    await close(tester);
  });

  testWidgets('colorear: tocar una parte la pinta', (tester) async {
    await open(tester, '/crear/colorear');
    final canvas = tester.getRect(find.byKey(const ValueKey('figura')));
    final side = canvas.shortestSide / 100;
    final origin =
        canvas.center - Offset(canvas.shortestSide, canvas.shortestSide) / 2;
    await tester.tapAt(origin + const Offset(50, 30) * side);
    await tapKey(tester, 'color-2');
    await tester.tapAt(origin + const Offset(50, 50) * side);
    await tapKey(tester, 'color-7');
    await tester.tapAt(origin + const Offset(50, 80) * side);
    await tester.pump();
    await shot(tester, '11-colorear');
    await tester.tap(find.bySemanticsLabel('Guardar'));
    await pumps(tester);
    final w = (await works(tester)).single as PaintWork;
    expect(w.colors, [null, 2, 0, 7, null, null]);
    await close(tester);
  });

  testWidgets('áreas: hasta tres, y el inicio las muestra primero', (
    tester,
  ) async {
    final id = await playerId(tester);
    await open(tester, '/areas/$id', size: const Size(360, 720));
    expect(find.byType(AreasScreen), findsOneWidget);
    for (final a in [Area.memoria, Area.emociones, Area.escritura]) {
      await tapKey(tester, 'area-${a.name}');
    }
    // La cuarta no entra.
    await tapKey(tester, 'area-letras');
    await shot(tester, '12-areas');
    await tester.tap(find.text('¡Listo!'));
    await pumps(tester);
    expect(find.byType(SubjectsScreen), findsOneWidget);
    for (final a in ['memoria', 'emociones', 'escritura']) {
      expect(find.byKey(ValueKey('inicio-$a')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('inicio-letras')), findsNothing);
    await shot(tester, '13-inicio-con-areas');
    await tapKey(tester, 'inicio-memoria');
    await pumps(tester);
    expect(find.byType(GameLevelsScreen), findsOneWidget);
    expect(speech.spoken.last, 'Memoria');
    await close(tester);
  });

  testWidgets('cada área lleva a una pantalla que existe', (tester) async {
    for (final a in Area.values) {
      await open(tester, a.route);
      expect(tester.takeException(), isNull, reason: a.name);
      expect(find.textContaining('Page Not Found'), findsNothing);
      await close(tester);
    }
  });

  testWidgets('borrar un jugador borra también sus obras y áreas', (
    tester,
  ) async {
    final id = await playerId(tester);
    await tester.runAsync(() async {
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      await c
          .read(worksRepositoryProvider)
          .add(id, (i) => DrawingWork(id: i, lines: const []));
      await c.read(settingsRepositoryProvider).saveAreas(id, [Area.logica]);
      await c.read(playerRepositoryProvider).delete(id);
      expect(await db.select(db.appPrefs).get(), isEmpty);
    });
  });

  const routes = [
    '/inicio',
    '/juegos',
    '/juegos/logica',
    '/juego/mem-numeros-8',
    '/juego/rompe-12',
    '/juego/serie-3',
    '/juego/sombra-5',
    '/juego/clasifica-tamano',
    '/juego/letra-todas',
    '/juego/emo-conocer',
    '/juego/emo-tocar-4',
    '/juego/emo-pasa-1',
    '/crear',
    '/crear/escena',
    '/crear/dibujo',
    '/crear/colorear',
    '/trazar',
    '/trazar/m',
    '/areas/1',
    '/matematicas',
  ];

  testWidgets('con letra grande nada se sale', (tester) async {
    for (final route in routes) {
      await open(tester, route, size: const Size(320, 568), textScale: 1.3);
      expect(tester.takeException(), isNull, reason: route);
      await close(tester);
    }
  });

  testWidgets('tablet: nada se sale', (tester) async {
    for (final route in routes) {
      await open(tester, route, size: const Size(1280, 800));
      if (route.contains('rompe') || route.contains('letra')) {
        await shot(tester, '14-tablet${route.replaceAll('/', '-')}');
      }
      expect(tester.takeException(), isNull, reason: route);
      await close(tester);
    }
  });
}
