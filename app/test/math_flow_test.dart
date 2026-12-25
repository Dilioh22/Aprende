// Matemáticas de punta a punta, con las rutas reales de la app, en un teléfono
// chico (360 x 568 dp útiles) y con la fuente real.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/math/math_levels.dart';
import 'package:silabilandia/domain/math/math_speech.dart';
import 'package:silabilandia/features/home/subjects_screen.dart';
import 'package:silabilandia/features/lesson/result_view.dart';
import 'package:silabilandia/features/map/map_screen.dart';
import 'package:silabilandia/features/math/math_lesson_screen.dart';
import 'package:silabilandia/features/math/math_map_screen.dart';
import 'package:silabilandia/features/math/math_views.dart';
import 'package:silabilandia/features/math/operation_view.dart';
import 'package:silabilandia/features/math/table_screen.dart';
import 'package:silabilandia/features/math/tables_screen.dart';

class FakeSpeech implements SpeechService {
  final List<String> spoken = [];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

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

  Future<void> pumps(WidgetTester tester, [int times = 6]) async {
    for (var i = 0; i < times; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester,
    String route, {
    Size size = const Size(360, 568),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      if ((await db.select(db.players).get()).isEmpty) {
        await db
            .into(db.players)
            .insert(PlayersCompanion.insert(name: 'Lía', avatar: 'lalo'));
      }
    });
    router.go(route);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          speechServiceProvider.overrideWithValue(speech),
        ],
        child: MaterialApp.router(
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
    );
    await pumps(tester, 10);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final f = find.byKey(ValueKey(key));
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// Resuelve el ejercicio que se ve.
  Future<void> solve(WidgetTester tester) async {
    Future<void> tapItems(int n, bool Function(int) wanted) async {
      for (var i = 0, done = 0; done < n; i++) {
        if (!wanted(i)) continue;
        await tapKey(tester, 'item-$i');
        done++;
      }
    }

    T? view<T extends Widget>() =>
        tester.widgetList<T>(find.byType(T)).firstOrNull;
    if (view<MeetNumberView>() case final v?) {
      if (v.activity.number == 0) {
        await tester.tap(find.text('Siguiente ▶'));
      }
      await tapItems(v.activity.number, (_) => true);
    } else if (view<PickNumberView>() case final v?) {
      await tapKey(tester, 'option-${v.activity.number}');
    } else if (view<CountItemsView>() case final v?) {
      await tapKey(tester, 'option-${v.activity.answer}');
    } else if (view<TakeItemsView>() case final v?) {
      final a = v.activity;
      await tapItems(a.number, (i) => a.items[i] == a.target);
    } else if (view<OrderNumbersView>() case final v?) {
      for (final n in [...v.activity.numbers]..sort()) {
        await tapKey(tester, 'order-$n');
      }
    } else if (view<MoreItemsView>() case final v?) {
      final a = v.activity;
      final more = a.leftCount > a.rightCount ? a.leftCount : a.rightCount;
      await tapKey(tester, 'group-$more');
    } else if (view<OperationView>() case final v?) {
      await tapKey(tester, 'option-${v.activity.answer}');
    } else {
      fail('no hay ejercicio');
    }
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  }

  Future<void> play(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      if (find.byType(ResultView).evaluate().isNotEmpty) return;
      await solve(tester);
    }
    fail('la lección no terminó');
  }

  Future<Map<String, int>> saved(WidgetTester tester) async => {
    for (final r in (await tester.runAsync(
      () => db.select(db.levelProgress).get(),
    ))!)
      '${r.bookId}/${r.levelId}': r.stars,
  };

  testWidgets('la app abre en Español o Matemáticas, y se vuelve', (
    tester,
  ) async {
    await open(tester, '/inicio');
    expect(find.byType(SubjectsScreen), findsOneWidget);
    expect(speech.spoken, contains(kChooseSubject));
    expect(find.text('¡Hola, Lía!'), findsOneWidget);

    await tester.ensureVisible(find.text(kMath));
    await tester.pump();
    await tester.tap(find.text(kMath));
    await pumps(tester);
    expect(find.byType(MathMapScreen), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp('^Elegir materia')).first);
    await pumps(tester);
    expect(find.byType(SubjectsScreen), findsOneWidget);

    await tester.ensureVisible(find.text(kSpanish));
    await tester.pump();
    await tester.tap(find.text(kSpanish));
    await pumps(tester, 15);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  // Los mundos en grupos, para no jugarlos todos en una sola prueba.
  for (final w in mathWorlds) {
    testWidgets('${w.nombre}: todos los niveles se juegan y se guardan', (
      tester,
    ) async {
      for (final level in mathLevelsOf(w.numero)) {
        await open(tester, '/mate/${level.id}');
        expect(find.byType(MathLessonScreen), findsOneWidget);
        await play(tester);
        await pumps(tester);
        expect(
          (await saved(tester))['$mathBookId/${level.id}'],
          3,
          reason: level.id,
        );
        expect(tester.takeException(), isNull, reason: level.id);
        await close(tester);
      }
    });
  }

  testWidgets('un fallo señala la respuesta y quita puntos', (tester) async {
    await open(tester, '/mate/tabla2');
    final a = tester.widget<OperationView>(find.byType(OperationView)).activity;
    final wrong = a.options.firstWhere((o) => o != a.answer);
    expect(find.byKey(const ValueKey('operation-group-0')), findsNothing);
    await tapKey(tester, 'option-$wrong');
    await tester.pump(const Duration(seconds: 1));
    // Con el fallo aparecen los objetos para contar.
    expect(find.byKey(const ValueKey('operation-group-0')), findsOneWidget);
    await play(tester);
    await pumps(tester);
    expect(find.text('10/10'), findsNothing);
    expect(await saved(tester), contains('$mathBookId/tabla2'));
    await close(tester);
  });

  testWidgets('"Siguiente" abre el nivel que sigue', (tester) async {
    await open(tester, '/mate/n1');
    await play(tester);
    await pumps(tester);
    final next = find.textContaining('Siguiente');
    await tester.ensureVisible(next);
    await tester.pump();
    await tester.tap(next);
    await pumps(tester, 10);
    expect(
      tester
          .widget<MathLessonScreen>(find.byType(MathLessonScreen).last)
          .levelId,
      'n2',
    );
    expect(find.byType(MeetNumberView), findsOneWidget);
    await close(tester);
  });

  testWidgets('el mapa abre el primer nivel de cada mundo y no el segundo', (
    tester,
  ) async {
    await open(tester, '/matematicas');
    final locked = find.bySemanticsLabel(RegExp('[Bb]loqueado'));
    expect(
      locked.evaluate().length,
      mathLevels.length - mathWorlds.length,
    );
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('las tablas se oyen, se tocan y se practican', (tester) async {
    await open(tester, '/matematicas');
    await tester.tap(find.bySemanticsLabel('Las tablas'));
    await pumps(tester);
    expect(find.byType(TablesScreen), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Tabla del 2\b')));
    await pumps(tester);
    expect(find.byType(TableScreen), findsOneWidget);
    expect(speech.spoken.last, sayTable(2));

    await tester.tap(find.bySemanticsLabel(sayFact(2, 3)));
    await tester.pump();
    expect(speech.spoken.last, sayFact(2, 3));

    speech.spoken.clear();
    await tester.tap(find.text('Escuchar'));
    for (var i = 0; i < 11; i++) {
      await tester.pump(TableScreen.factTime);
    }
    await tester.pump(const Duration(milliseconds: 400));
    expect(speech.spoken, [for (final b in kTables) sayFact(2, b)]);
    expect(find.text('Escuchar'), findsOneWidget);

    await tester.tap(find.text('Practicar'));
    await pumps(tester, 10);
    expect(find.byType(OperationView), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('con letra grande nada se sale', (tester) async {
    for (final route in [
      '/inicio',
      '/matematicas',
      '/tablas',
      '/tabla/10',
      '/mate/n20-repaso',
      '/mate/n19-20',
      '/mate/suma-20',
      '/mate/tabla9',
    ]) {
      await open(tester, route, size: const Size(320, 568), textScale: 1.3);
      expect(tester.takeException(), isNull, reason: route);
      await close(tester);
    }
  });

  testWidgets('tablet: nada se sale', (tester) async {
    for (final route in ['/inicio', '/matematicas', '/tablas', '/tabla/7']) {
      await open(tester, route, size: const Size(1280, 800));
      expect(tester.takeException(), isNull, reason: route);
      await close(tester);
    }
  });
}
