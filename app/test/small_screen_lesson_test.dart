// La lección real (LessonScreen) en un teléfono chico: 360 x 568 dp útiles
// (360 x 640 menos barras de estado y navegación) y la fuente real Nunito.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/figura/palabras_3d.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/syllabifier.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';
import 'package:silabilandia/features/lesson/memory_view.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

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

const _allTutorials = [
  'look',
  'learn',
  'syllable',
  'repeat',
  'image',
  'memory',
  'build',
  'sentence',
  'trace',
];

void main() {
  late AppDatabase db;
  late FakeSpeech speech;

  setUpAll(() async {
    final loader = FontLoader(kAppFontFamily)
      ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
    await loader.load();
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    speech = FakeSpeech();
  });
  tearDown(() => db.close());

  /// Palabra de cada archivo de dibujo (para responder "¿Cómo se llama?").
  var wordByAsset = <String, String>{};

  Future<void> seed(WidgetTester tester) async {
    await tester.runAsync(() async {
      final id = await db
          .into(db.players)
          .insert(PlayersCompanion.insert(name: 'Jugador', avatar: 'lalo'));
      for (final t in _allTutorials) {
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
    });
  }

  Widget app(String levelId, {bool reduceMotion = false}) => ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      speechServiceProvider.overrideWithValue(speech),
      bookRepositoryProvider.overrideWithValue(
        BookRepository(bundle: PlatformAssetBundle()),
      ),
    ],
    child: MaterialApp(
      theme: buildTheme(),
      builder: reduceMotion
          ? (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            )
          : null,
      home: LessonScreen(levelId: levelId),
    ),
  );

  Future<void> pumpSmall(
    WidgetTester tester,
    Widget widget,
    String text, {
    double height = 568,
  }) async {
    tester.view
      ..physicalSize = Size(360, height)
      ..devicePixelRatio = 1;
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
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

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

  /// Rectángulo visible del scroll de la actividad que contiene [f].
  Rect viewportOf(WidgetTester tester, Finder f) => tester.getRect(
    find.ancestor(of: f, matching: find.byType(Scrollable)).first,
  );

  ScrollPosition scrollOf(WidgetTester tester, Finder f) => tester
      .state<ScrollableState>(
        find.ancestor(of: f, matching: find.byType(Scrollable)).first,
      )
      .position;

  void expectInside(Rect inner, Rect outer, String what) {
    expect(
      inner.top >= outer.top - 0.5 && inner.bottom <= outer.bottom + 0.5,
      isTrue,
      reason: '$what en $inner, fuera de la vista $outer',
    );
  }

  testWidgets('Mira: "Seguir ▶" se ve sin desplazar a 360x568', (
    tester,
  ) async {
    await seed(tester);
    await pumpSmall(tester, app('m'), 'Mira y escucha');
    expect(await prompt(tester), 'Mira y escucha');
    final seguir = find.text('Seguir ▶');
    expect(seguir, findsOneWidget);
    expect(scrollOf(tester, seguir).pixels, 0);
    expectInside(
      tester.getRect(
        find.ancestor(of: seguir, matching: find.byType(OptionButton)),
      ),
      viewportOf(tester, seguir),
      'Seguir',
    );
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('Aprende: al terminar, "Practicar ▶" queda a la vista', (
    tester,
  ) async {
    await seed(tester);
    await pumpSmall(tester, app('m'), 'Mira y escucha');
    final seguir = find.text('Seguir ▶');
    await tester.ensureVisible(seguir);
    await tester.tap(seguir);
    await settle(tester);
    expect(await prompt(tester), startsWith('Toca la '));

    var guard = 0;
    while ((await prompt(tester)).startsWith('Toca la ') && guard++ < 40) {
      final p = await prompt(tester);
      final isSyl = p.startsWith('Toca la sílaba');
      final key = Key('${isSyl ? 'syl' : 'word'}-${p.split(': ').last}');
      final tile = find.byKey(key);
      await tester.ensureVisible(tile);
      await tester.pump();
      await tester.tap(tile);
      // El niño vuelve arriba (al contador) antes del mensaje final.
      scrollOf(tester, tile).jumpTo(0);
      await settle(tester);
    }
    expect(await prompt(tester), '¡Muy bien! Ya sabes todo');
    await tester.pump(const Duration(milliseconds: 400));
    final practicar = find.text('Practicar ▶');
    expect(scrollOf(tester, practicar).maxScrollExtent, greaterThan(0));
    expectInside(
      tester.getRect(
        find.ancestor(of: practicar, matching: find.byType(OptionButton)),
      ),
      viewportOf(tester, practicar),
      'Practicar',
    );
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  // ---- Jugador automático hasta una actividad (decide por el globo) ----

  Finder unusedOption(String label) => find.byWidgetPredicate(
    (w) => w is OptionButton && w.label == label && w.state != OptionState.used,
  );

  Future<void> tapFinder(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f.first);
    await tester.pump();
    await tester.tap(f.first);
    await tester.pump(const Duration(milliseconds: 50));
  }

  String wordOfPicture(WidgetTester tester) {
    final pic = find.byType(WordImage);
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
    return wordByAsset[asset]!;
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

  /// Juega hasta que el globo diga [stopAt] (sin resolver esa actividad).
  Future<void> playUntil(WidgetTester tester, String stopAt) async {
    for (var step = 0; step < 60; step++) {
      final p = await prompt(tester);
      if (p == stopAt) return;
      if (p == 'Mira y escucha') {
        await tapFinder(tester, find.text('Seguir ▶'));
      } else if (p.startsWith('Toca la ')) {
        final isSyl = p.startsWith('Toca la sílaba');
        await tapFinder(
          tester,
          find.byKey(Key('${isSyl ? 'syl' : 'word'}-${p.split(': ').last}')),
        );
      } else if (p.startsWith('¡Muy bien!')) {
        await tapFinder(tester, find.text('Practicar ▶'));
      } else if (p == 'Escucha y toca la sílaba correcta') {
        await hearTarget(tester);
        await tapFinder(tester, unusedOption(speech.last));
      } else if (p == kListenRepeat) {
        await tapFinder(tester, find.text('Saltar ▶'));
      } else if (p == '¿Cómo se llama?') {
        await tapFinder(tester, unusedOption(wordOfPicture(tester)));
      } else if (p == 'Busca las parejas') {
        await playMemory(tester);
      } else if (p == 'Ordena la palabra') {
        await hearTarget(tester);
        for (final s in syllabify(speech.last)) {
          await tapFinder(tester, unusedOption(s));
        }
      } else if (p == 'Escucha y ordena la frase') {
        await hearTarget(tester);
        for (final w in speech.last.split(' ')) {
          await tapFinder(tester, unusedOption(w));
        }
      } else {
        fail('mensaje desconocido: "$p"');
      }
      await settle(tester);
    }
    fail('no se llegó a "$stopAt"');
  }

  testWidgets('Armar en pantalla chica con scroll real: arrastrar coloca la '
      'sílaba y no mueve el scroll', (tester) async {
    await seed(tester);
    // Con botones compactos las fichas caben en una fila: para que el scroll
    // siga siendo real, la pantalla es aún más baja que 568.
    await pumpSmall(tester, app('m'), 'Mira y escucha', height: 420);
    await playUntil(tester, 'Ordena la palabra');
    await hearTarget(tester);
    final slots = find.byKey(const Key('build-slots'));
    final position = scrollOf(tester, slots);
    // El contenido de verdad se desplaza a este tamaño (si no, la prueba
    // del scroll sería vacía).
    expect(position.maxScrollExtent, greaterThan(0));

    final first = syllabify(speech.last).first;
    final chip = unusedOption(first).first;
    await tester.ensureVisible(chip);
    await tester.pump();
    // Desde una posición intermedia: si el scroll robara el gesto, arrastrar
    // hacia arriba lo movería (en el tope quedaría recortado y no se vería).
    // Ficha justo encima del borde inferior de la vista.
    final shift =
        viewportOf(tester, slots).bottom - 8 - tester.getRect(chip).bottom;
    // Al menos 24 px de margen hasta el tope: un robo hacia arriba se vería.
    position.jumpTo(
      (position.pixels - shift).clamp(1.0, position.maxScrollExtent - 24),
    );
    await tester.pump();
    expect(position.pixels, greaterThan(0));
    expect(position.pixels, lessThan(position.maxScrollExtent - 20));
    final vp = viewportOf(tester, slots);
    // El dedo se apoya en el centro de la ficha y suelta en las casillas.
    expect(vp.contains(tester.getCenter(chip)), isTrue, reason: 'ficha');
    expect(vp.contains(tester.getCenter(slots)), isTrue, reason: 'casillas');
    final before = position.pixels;
    final start = tester.getCenter(chip);
    final target = tester.getCenter(slots);
    final g = await tester.startGesture(start);
    await tester.pump();
    for (var k = 1; k <= 8; k++) {
      await g.moveTo(start + (target - start) * (k / 8));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 50));

    expect(position.pixels, before, reason: 'el arrastre movió el scroll');
    expect(
      find.byWidgetPredicate(
        (w) => w is OptionButton && w.label == first && w.state == OptionState.used,
      ),
      findsOneWidget,
      reason: 'la ficha arrastrada quedó usada',
    );
    expect(
      find.descendant(of: slots, matching: find.text(first)),
      findsOneWidget,
      reason: 'la sílaba está en las casillas',
    );
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('Trazo en pantalla chica con scroll real: dibujar agrega un '
      'trazo y no mueve el scroll', (tester) async {
    await seed(tester);
    await pumpSmall(tester, app('m'), 'Mira y escucha', height: 420);
    await playUntil(tester, 'Ahora cópiala');
    final canvas = find.byKey(const Key('trace-canvas'));
    expect(canvas, findsOneWidget);
    final position = scrollOf(tester, canvas);
    expect(position.maxScrollExtent, greaterThan(0));
    int strokes() =>
        (tester.widget<CustomPaint>(canvas).painter! as TracePainter)
            .strokes
            .length;
    await tester.ensureVisible(canvas);
    await tester.pump();
    final before = position.pixels;
    final n = strokes();
    final c = tester.getCenter(canvas);
    // Trazo casi vertical: el que más se parece a desplazar.
    final g = await tester.startGesture(c - const Offset(0, 60));
    for (var k = 1; k <= 8; k++) {
      await g.moveTo(c + Offset(k.isEven ? 6 : -6, -60.0 + 15 * k));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 50));
    expect(strokes(), n + 1);
    expect(position.pixels, before, reason: 'el trazo movió el scroll');
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  // ---- Barra de avance y reducir movimiento ----

  /// Avance que anuncia la barra (Semantics 'Avance N por ciento').
  double announced(WidgetTester tester) {
    final sem = tester.widget<Semantics>(
      find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.label ?? '').startsWith('Avance '),
      ),
    );
    return int.parse(sem.properties.label!.split(' ')[1]) / 100;
  }

  double barWidth(WidgetTester tester) => tester
      .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
      .widthFactor!;

  Future<void> tapSeguirOneFrame(WidgetTester tester) async {
    final seguir = find.text('Seguir ▶');
    await tester.ensureVisible(seguir);
    await tester.pump();
    expect(barWidth(tester), 0);
    await tester.tap(seguir);
    await tester.pump();
  }

  testWidgets('con reducir movimiento la barra salta al avance al instante', (
    tester,
  ) async {
    await seed(tester);
    await pumpSmall(tester, app('m', reduceMotion: true), 'Mira y escucha');
    await tapSeguirOneFrame(tester);
    final target = announced(tester);
    expect(target, greaterThan(0));
    expect(barWidth(tester), closeTo(target, 0.006));
    await disposeApp(tester);
  });

  testWidgets('sin reducir movimiento la barra avanza animada (control)', (
    tester,
  ) async {
    await seed(tester);
    await pumpSmall(tester, app('m'), 'Mira y escucha');
    await tapSeguirOneFrame(tester);
    final target = announced(tester);
    expect(target, greaterThan(0));
    expect(barWidth(tester), lessThan(target - 0.006));
    await tester.pump(const Duration(milliseconds: 250));
    final mid = barWidth(tester);
    expect(mid, greaterThan(0));
    expect(mid, lessThan(target - 0.006));
    await tester.pump(const Duration(milliseconds: 400));
    expect(barWidth(tester), closeTo(target, 0.006));
    await disposeApp(tester);
  });
}
