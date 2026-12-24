import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';
import 'package:silabilandia/core/figura/palabras_3d.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/speech/voice_recorder.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/syllabifier.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';
import 'package:silabilandia/features/lesson/memory_view.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/repeat_view.dart';
import 'package:silabilandia/features/lesson/result_view.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

import 'fake_voice_recorder.dart';
import 'trace_helper.dart';

class FakeSpeech implements SpeechService {
  String last = '';
  final List<String> spoken = [];

  @override
  Future<void> speak(String text) async {
    last = text;
    spoken.add(text);
  }

  @override
  Future<void> stop() async {}
}

/// Lo que el jugador automático vio y comprobó durante el nivel.
class PlayLog {
  final List<String> tutorialTitles = [];
  int learnWrongTaps = 0;
  bool hintAbsentAfterFirstWrong = false;
  bool hintShownAfterSecondWrong = false;
  bool dragPlaced = false;
  bool sawTraceStep = false;
  bool strokeDrawn = false;
  bool listoTapped = false;
  bool sawPracticeBanner = false;
  int steps = 0;
}

void main() {
  late AppDatabase db;
  late FakeSpeech speech;
  late Map<String, String> wordByAsset;
  late FakeVoiceRecorder recorder;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    speech = FakeSpeech();
    recorder = FakeVoiceRecorder();
  });
  tearDown(() => db.close());

  /// Crea el jugador (y, si se pide, marca como vistos estos tutoriales).
  Future<void> seed(WidgetTester tester, {List<String> seen = const []}) async {
      await tester.runAsync(() async {
        final id = await db
            .into(db.players)
            .insert(PlayersCompanion.insert(name: 'Jugador', avatar: 'lalo'));
        for (final t in seen) {
          await db
              .into(db.tutorialsSeen)
              .insert(
                TutorialsSeenCompanion.insert(playerId: id, activityType: t),
              );
        }
        final book = await BookRepository(
          bundle: PlatformAssetBundle(),
        ).load('silabilandia');
        wordByAsset = {
          for (final e in book.imagenes.entries) palabra3d(e.value) ?? e.value: e.key,
        };
        // Ningún dibujo se repite: la inversión es exacta.
        expect(wordByAsset.length, book.imagenes.length);
      });
  }

  Widget app(String levelId, {bool reduceMotion = false}) => ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      speechServiceProvider.overrideWithValue(speech),
      voiceRecorderProvider.overrideWithValue(recorder),
      bookRepositoryProvider.overrideWithValue(
        BookRepository(bundle: PlatformAssetBundle()),
      ),
    ],
    child: MaterialApp(
      builder: reduceMotion
          ? (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            )
          : null,
      home: LessonScreen(levelId: levelId),
    ),
  );

  /// Igual que [app] pero dentro de un router: salir lleva a 'MAPA'.
  Widget appWithRouter(String levelId) => ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      speechServiceProvider.overrideWithValue(speech),
      voiceRecorderProvider.overrideWithValue(recorder),
      bookRepositoryProvider.overrideWithValue(
        BookRepository(bundle: PlatformAssetBundle()),
      ),
    ],
    child: MaterialApp.router(
      routerConfig: GoRouter(
        initialLocation: '/level/$levelId',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('MAPA')),
          ),
          GoRoute(
            path: '/level/:id',
            builder: (_, state) =>
                LessonScreen(levelId: state.pathParameters['id']!),
          ),
        ],
      ),
    ),
  );

  Future<void> pumpUntilText(
    WidgetTester tester,
    Widget widget,
    String text,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 1400)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(widget);
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text(text).evaluate().isNotEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// El niño espera a que Lalo termine la instrucción para oír el objetivo.
  Future<void> hearTarget(WidgetTester tester) =>
      tester.pump(kListenTapSyllableWait);

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    // Más que lo que tarda en sonar la palabra o la frase completa antes de avanzar.
    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pump();
  }

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  /// Mensaje actual del globo (se pinta un cuadro antes para no leer uno viejo).
  Future<String> prompt(WidgetTester tester) async {
    await tester.pump();
    final bubble = find.byKey(const Key('lesson-bubble'));
    if (bubble.evaluate().isEmpty) return '';
    final texts = find.descendant(of: bubble, matching: find.byType(Text));
    for (final e in texts.evaluate()) {
      final t = e.widget as Text;
      if (t.data != null && t.data!.isNotEmpty) return t.data!;
    }
    return '';
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    final f = find.text(label);
    await tester.ensureVisible(f.first);
    await tester.tap(f.first);
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> tapFinder(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f.first);
    await tester.tap(f.first);
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// Botón de opción con ese texto que aún no se usó.
  Finder unusedOption(String label) => find.byWidgetPredicate(
    (w) => w is OptionButton && w.label == label && w.state != OptionState.used,
  );

  /// Palabra del dibujo, deducida del archivo (jpg/svg) y no de la lógica.
  String wordOfPicture(WidgetTester tester) {
    final pic = find.byType(WordImage);
    expect(pic, findsOneWidget);
    final imgs = find.descendant(of: pic, matching: find.byType(Image));
    String asset;
    if (imgs.evaluate().isNotEmpty) {
      var p = tester.widget<Image>(imgs.first).image;
      while (p is ResizeImage) {
        p = p.imageProvider;
      }
      asset = (p as AssetImage).assetName;
    } else {
      final svg = tester.widget<SvgPicture>(
        find.descendant(of: pic, matching: find.byType(SvgPicture)),
      );
      asset = (svg.bytesLoader as SvgAssetLoader).assetName;
    }
    final word = wordByAsset[asset];
    expect(word, isNotNull, reason: 'dibujo sin palabra: $asset');
    return word!;
  }

  Finder hintIn(Key tile) =>
      find.descendant(of: find.byKey(tile), matching: find.byKey(const Key('learn-hint')));

  /// Aprende: toca lo que se pide; una vez comete dos fallos seguidos.
  Future<void> playLearn(
    WidgetTester tester,
    PlayLog log, {
    required bool wrongTwice,
  }) async {
    var pending = wrongTwice;
    final done = <String>{};
    var guard = 0;
    while ((await prompt(tester)).startsWith('Toca la ') && guard++ < 40) {
      final p = await prompt(tester);
      if (find.text(kPracticing).evaluate().isNotEmpty) {
        log.sawPracticeBanner = true;
      }
      final isSyl = p.startsWith('Toca la sílaba');
      final id = '${isSyl ? 'syl' : 'word'}-${p.split(': ').last}';
      final target = Key(id);
      if (pending) {
        pending = false;
        final wrongKeys = find
            .byWidgetPredicate((w) {
              final k = w.key;
              return k is ValueKey<String> &&
                  (k.value.startsWith('syl-') || k.value.startsWith('word-')) &&
                  k.value != id &&
                  !done.contains(k.value);
            })
            .evaluate()
            .map((e) => e.widget.key! as ValueKey<String>)
            .toList();
        expect(wrongKeys.length, greaterThanOrEqualTo(2));
        await tapFinder(tester, find.byKey(wrongKeys[0]));
        log.learnWrongTaps++;
        log.hintAbsentAfterFirstWrong = hintIn(target).evaluate().isEmpty;
        expect(wrongKeys[0], isNot(wrongKeys[1]));
        await tapFinder(tester, find.byKey(wrongKeys[1]));
        log.learnWrongTaps++;
        log.hintShownAfterSecondWrong = hintIn(target).evaluate().length == 1;
      }
      await tapFinder(tester, find.byKey(target));
      done.add(id);
      await settle(tester);
    }
    if ((await prompt(tester)).startsWith('¡Muy bien!')) {
      await tapLabel(tester, 'Practicar ▶');
    }
  }

  /// Arma la palabra: toque, y el primer Armar de la partida con un arrastre.
  Future<void> playBuild(
    WidgetTester tester,
    PlayLog log, {
    required bool dragFirst,
  }) async {
    final word = speech.last;
    final syls = syllabify(word);
    for (var i = 0; i < syls.length; i++) {
      final chip = unusedOption(syls[i]);
      await tester.ensureVisible(chip.first);
      if (dragFirst && i == 0) {
        // Que el arrastre no lo robe el scroll se prueba con scroll real en
        // small_screen_lesson_test.dart (a 800x1400 aquí nada se desplaza).
        final slots = find.byKey(const Key('build-slots'));
        final start = tester.getCenter(chip.first);
        final target = tester.getCenter(slots);
        final g = await tester.startGesture(start);
        await tester.pump();
        for (var k = 1; k <= 6; k++) {
          await g.moveTo(start + (target - start) * (k / 6));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await g.up();
        await tester.pump(const Duration(milliseconds: 50));
        log.dragPlaced = find
            .byWidgetPredicate(
              (w) =>
                  w is OptionButton &&
                  w.label == syls[0] &&
                  w.state == OptionState.used,
            )
            .evaluate()
            .isNotEmpty &&
            find
                .descendant(of: slots, matching: find.text(syls[0]))
                .evaluate()
                .isNotEmpty;
      } else {
        await tester.tap(chip.first);
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
  }

  /// Frases: palabras en orden (siempre la primera ficha sin usar).
  Future<void> playSentence(WidgetTester tester, PlayLog log) async {
    for (final w in speech.last.split(' ')) {
      await tapFinder(tester, unusedOption(w));
    }
    await settle(tester);
  }

  /// Trazo: un garabato, que no vale, y luego lo que se pide.
  Future<void> playTrace(WidgetTester tester, PlayLog log) async {
    log.sawTraceStep = true;
    final canvas = find.byKey(const Key('trace-canvas'));
    expect(canvas, findsOneWidget);
    int strokes() => (tester.widget<CustomPaint>(canvas).painter! as TracePainter)
        .strokes
        .length;
    // A 800x1400 esto no se desplaza; el caso con scroll real está en
    // small_screen_lesson_test.dart.
    final scroll = tester.state<ScrollableState>(
      find.ancestor(of: canvas, matching: find.byType(Scrollable)).first,
    );
    final before = scroll.position.pixels;
    final n = strokes();
    final c = tester.getCenter(canvas);
    final g = await tester.startGesture(c - const Offset(120, 0));
    for (var k = 1; k <= 8; k++) {
      await g.moveTo(c + Offset(-120.0 + 30 * k, k.isEven ? 25 : -25));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 50));
    log.strokeDrawn = strokes() == n + 1;
    expect(scroll.position.pixels, before, reason: 'el trazo movió el scroll');
    // Ese garabato no vale: hay que borrarlo y repasar las letras.
    await tapLabel(tester, '✔ Listo');
    expect(await prompt(tester), kTryAgain);
    await tapLabel(tester, '🧽');
    await tracePhrase(tester);
    await tapLabel(tester, '✔ Listo');
    log.listoTapped = true;
    // Es la última actividad: se para justo al salir la pantalla final, para
    // que se pueda comprobar su confeti.
    for (var i = 0; i < 60 && find.byType(ResultView).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Memoria: destapa cada sílaba y luego su dibujo.
  Future<void> playMemory(WidgetTester tester) async {
    final cards = tester
        .widget<MemoryView>(find.byType(MemoryView))
        .activity
        .cards;
    for (var i = 0; i < cards.length; i++) {
      if (cards[i].isImage) continue;
      final j = cards.indexWhere(
        (c) => c.isImage && c.pair.syllable == cards[i].pair.syllable,
      );
      await tapFinder(tester, find.byKey(Key('memory-$i')));
      await tapFinder(tester, find.byKey(Key('memory-$j')));
    }
  }

  /// Repite: se graba, oye las dos voces y sigue.
  Future<void> playRepeat(WidgetTester tester) async {
    await tapFinder(tester, find.byKey(const Key('repeat-mic')));
    await tester.pump(kMinRecording);
    await tapFinder(tester, find.byKey(const Key('repeat-mic')));
    await tester.pump(kSyllableWait);
    recorder.finishPlaying();
    await tester.pump();
    await tapLabel(tester, 'Seguir ▶');
  }

  /// Jugador automático: decide por el mensaje del búho y por lo que se ve.
  Future<PlayLog> playLevel(
    WidgetTester tester, {
    bool dragOneBuild = true,
    bool wrongTwiceInLearn = true,
  }) async {
    final log = PlayLog();
    var dragPending = dragOneBuild;
    var learnPending = wrongTwiceInLearn;
    for (var step = 0; step < 80; step++) {
      log.steps = step;
      final p = await prompt(tester);
      if (find.byType(ResultView).evaluate().isNotEmpty) return log;

      if (find.text('¡Vamos!').evaluate().isNotEmpty) {
        log.tutorialTitles.add(p);
        await tapLabel(tester, '¡Vamos!');
      } else if (p == 'Mira y escucha') {
        await tapLabel(tester, 'Seguir ▶');
      } else if (p.startsWith('Toca la ') || p.startsWith('¡Muy bien!')) {
        await playLearn(tester, log, wrongTwice: learnPending);
        learnPending = false;
      } else if (p == 'Escucha y toca la sílaba correcta') {
        await hearTarget(tester);
        await tapFinder(tester, unusedOption(speech.last));
      } else if (p == kListenRepeat) {
        await playRepeat(tester);
      } else if (p == '¿Cómo se llama?') {
        await tapFinder(tester, unusedOption(wordOfPicture(tester)));
      } else if (p == 'Busca las parejas') {
        await playMemory(tester);
      } else if (p == 'Ordena la palabra') {
        await hearTarget(tester);
        await playBuild(tester, log, dragFirst: dragPending);
        dragPending = false;
      } else if (p == 'Escucha y ordena la frase') {
        await hearTarget(tester);
        await playSentence(tester, log);
      } else if (p == kCopyIt) {
        await playTrace(tester, log);
        continue;
      } else {
        fail('mensaje desconocido en el paso $step: "$p"');
      }
      await settle(tester);
    }
    fail('el nivel no terminó en 80 pasos');
  }

  /// Mismo instante para el control positivo (movimiento normal) y el negativo
  /// (reducir movimiento): justo tras aparecer la pantalla final.
  Future<void> pumpToEndScreen(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Fin de test: deja correr las animaciones de la pantalla final y desmonta.
  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 2));
    await disposeApp(tester);
  }

  testWidgets('juega el nivel v completo (jugador nuevo: tutoriales y práctica)', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await seed(tester);
    await pumpUntilText(tester, app('v'), 'Mira y escucha');

    final log = await playLevel(tester);

    expect(find.byType(ResultView), findsOneWidget);
    // El globo dice el mensaje de las estrellas ganadas (1, 2 o 3).
    expect(
      find.descendant(
        of: find.byKey(const Key('lesson-bubble')),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Text &&
              [1, 2, 3].map(resultMessage).contains(w.data),
        ),
      ),
      findsOneWidget,
    );
    // La figura del nivel celebra junto al globo; ni búho ni figura repetida.
    expect(find.byType(LaloMascot), findsNothing);
    expect(
      tester.widget<LevelFigure>(find.byType(LevelFigure)).estado,
      FiguraEstado.fiesta,
    );
    // Se dice el mensaje y cuántas estrellas ganó.
    expect(speech.spoken.any(allResultSpeech().contains), isTrue);

    // Ocho tarjetas (v no tiene frases), cada tipo una sola vez.
    expect(log.sawPracticeBanner, isTrue);
    expect(find.textContaining('no se pierden'), findsNothing);
    expect(log.tutorialTitles, hasLength(8));
    expect(log.tutorialTitles.toSet(), {
      'Mira y escucha',
      'Aprende',
      'Escucha y toca',
      'Repite y escúchate',
      '¿Cómo se llama?',
      'Busca las parejas',
      'Arma la palabra',
      'Traza con el dedo',
    });
    final seen = await tester.runAsync(() => db.select(db.tutorialsSeen).get());
    expect(seen!.map((t) => t.activityType).toSet(), {
      'look',
      'learn',
      'syllable',
      'repeat',
      'image',
      'memory',
      'build',
      'trace',
    });
    expect(seen, hasLength(8));

    // Fallos y pista de Aprende, y el arrastre: la ficha cae en las casillas.
    expect(log.learnWrongTaps, 2);
    expect(log.hintAbsentAfterFirstWrong, isTrue);
    expect(log.hintShownAfterSecondWrong, isTrue);
    expect(log.dragPlaced, isTrue);

    // Los fallos de Aprende fueron en la práctica del tutorial: no cuentan.
    final rows = await tester.runAsync(() => db.select(db.levelProgress).get());
    expect(rows, hasLength(1));
    expect(rows!.single.levelId, 'v');
    expect(rows.single.stars, 3);
    expect(rows.single.bestPoints, greaterThan(0));

    // Pantalla final: dibujo del nivel en 3D (el búho es SVG), sticker y botones.
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            RegExp(r'\.(png|jpg|webp)$')
                .hasMatch((w.image as AssetImage).assetName),
      ),
      findsOneWidget,
    );
    expect(find.text('¡Ganaste un sticker!'), findsOneWidget);
    expect(find.bySemanticsLabel('Repetir'), findsOneWidget);
    expect(find.bySemanticsLabel('Mapa'), findsOneWidget);
    expect(find.bySemanticsLabel('Siguiente'), findsOneWidget);

    // Control positivo: con movimiento normal el confeti SÍ se ve al aparecer
    // la pantalla final (el test de reducir movimiento mira el mismo instante).
    await pumpToEndScreen(tester);
    expect(find.text('⭐'), findsWidgets);

    // El confeti termina solo.
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('⭐'), findsNothing);

    await finish(tester);
    handle.dispose();
  });

  testWidgets(
    'juega el nivel m completo (tutoriales ya vistos: los fallos de Aprende cuentan)',
    (tester) async {
      await seed(
        tester,
        seen: ['look', 'learn', 'syllable', 'repeat', 'image', 'memory', 'build', 'sentence', 'trace'],
      );
      await pumpUntilText(tester, app('m'), 'Mira y escucha');

      final log = await playLevel(tester);

      expect(find.byType(ResultView), findsOneWidget);
      expect(log.tutorialTitles, isEmpty);
      expect(log.learnWrongTaps, 2);
      expect(log.hintAbsentAfterFirstWrong, isTrue);
      expect(log.hintShownAfterSecondWrong, isTrue);
      expect(log.dragPlaced, isTrue);
      expect(log.sawTraceStep, isTrue);
      expect(log.strokeDrawn, isTrue);
      expect(log.listoTapped, isTrue);

      // Exactamente dos fallos (los de Aprende): de 3 a 2 estrellas.
      final rows = await tester.runAsync(
        () => db.select(db.levelProgress).get(),
      );
      expect(rows, hasLength(1));
      expect(rows!.single.levelId, 'm');
      expect(rows.single.stars, 2);
      expect(rows.single.bestPoints, greaterThan(0));

      await finish(tester);
    },
  );

  testWidgets('con el nivel terminado salir no pide confirmación', (
    tester,
  ) async {
    await seed(tester);
    await pumpUntilText(tester, appWithRouter('v'), 'Mira y escucha');
    await playLevel(tester);
    expect(find.byType(ResultView), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Seguir jugando'), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('MAPA'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('con el nivel terminado el botón atrás del sistema va al mapa', (
    tester,
  ) async {
    await seed(tester);
    await pumpUntilText(tester, appWithRouter('v'), 'Mira y escucha');
    await playLevel(tester);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Seguir jugando'), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('MAPA'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('el nivel v se completa con reducir movimiento', (tester) async {
    await seed(tester);
    await pumpUntilText(
      tester,
      app('v', reduceMotion: true),
      'Mira y escucha',
    );

    final log = await playLevel(tester, dragOneBuild: false);

    expect(find.byType(ResultView), findsOneWidget);
    expect(log.tutorialTitles, hasLength(8));
    expect(log.hintShownAfterSecondWrong, isTrue);
    // Sin movimiento no hay confeti. Control positivo: el test 'v completo'
    // (mismo flujo, mismo instante vía pumpToEndScreen) sí ve '⭐'.
    await pumpToEndScreen(tester);
    expect(find.text('⭐'), findsNothing);

    final rows = await tester.runAsync(() => db.select(db.levelProgress).get());
    expect(rows, hasLength(1));
    expect(rows!.single.stars, 3);

    await finish(tester);
  });
}
