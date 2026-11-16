// La lección real (LessonScreen) en un teléfono chico: 360 x 568 dp útiles
// (360 x 640 menos barras de estado y navegación) y la fuente real Nunito.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';
import 'package:silabilandia/features/lesson/option_button.dart';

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
  'image',
  'build',
  'sentence',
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

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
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
}
