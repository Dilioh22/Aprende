import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/progress_repository.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';

/// Repositorio de progreso cuya lectura de tutoriales siempre falla.
class _FailingProgress extends ProgressRepository {
  // El nombre del padre es privado (_db): no se puede repetir aquí.
  // ignore: matching_super_parameters
  _FailingProgress(super.db);

  @override
  Future<bool> hasSeenTutorial(int playerId, String activityType) async =>
      throw StateError('detalle técnico secreto');
}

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

void main() {
  late AppDatabase db;
  late FakeSpeech speech;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    speech = FakeSpeech();
    // Con un único jugador la app lo usa directamente.
    await db
        .into(db.players)
        .insert(
          PlayersCompanion.insert(name: 'Jugador', avatar: 'lalo'),
        );
  });
  tearDown(() => db.close());

  Widget app(String levelId) => ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      speechServiceProvider.overrideWithValue(speech),
      // Un bundle nuevo por test: rootBundle cachea futuros de otros tests.
      bookRepositoryProvider.overrideWithValue(
        BookRepository(bundle: PlatformAssetBundle()),
      ),
    ],
    child: MaterialApp(home: LessonScreen(levelId: levelId)),
  );

  /// La lección dentro de un router real: salir navega al mapa ('MAPA').
  Widget appWithRouter(String levelId) => ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      speechServiceProvider.overrideWithValue(speech),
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

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump();
  }

  // Drift deja un Timer(0) al cancelar sus streams; se vacía tras desmontar.
  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    final f = find.text(label);
    await tester.ensureVisible(f.first);
    await tester.tap(f.first);
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('el mensaje va en el globo y hay un solo altavoz', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpUntilText(tester, app('v'), 'Mira y escucha');
    // La primera vez aparece la tarjeta de tutorial: se pasa a la práctica.
    if (find.text('¡Vamos!').evaluate().isNotEmpty) {
      await tapLabel(tester, '¡Vamos!');
      await settle(tester);
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('lesson-bubble')),
        matching: find.text('Mira y escucha'),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Escuchar otra vez'), findsOneWidget);
    await disposeApp(tester);
    handle.dispose();
  });

  testWidgets('sin desbordes en 360x640', (tester) async {
    await pumpUntilText(tester, app('v'), 'Mira y escucha');
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    if (find.text('¡Vamos!').evaluate().isNotEmpty) {
      await tapLabel(tester, '¡Vamos!');
      await settle(tester);
    }
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  group('salir de la lección', () {
    testWidgets('el botón volver pide confirmar; Seguir jugando se queda', (
      tester,
    ) async {
      await pumpUntilText(tester, appWithRouter('v'), 'Mira y escucha');
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Seguir jugando'), findsOneWidget);
      expect(find.text('Salir'), findsOneWidget);
      expect(find.text('MAPA'), findsNothing);
      await tester.tap(find.text('Seguir jugando'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Seguir jugando'), findsNothing);
      expect(find.byKey(const Key('lesson-bubble')), findsOneWidget);
      expect(find.text('MAPA'), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('confirmar Salir lleva al mapa', (tester) async {
      await pumpUntilText(tester, appWithRouter('v'), 'Mira y escucha');
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Salir'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('MAPA'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('el botón atrás del sistema también pide confirmar', (
      tester,
    ) async {
      await pumpUntilText(tester, appWithRouter('v'), 'Mira y escucha');
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Seguir jugando'), findsOneWidget);
      expect(find.text('MAPA'), findsNothing);
      await disposeApp(tester);
    });
  });

  group('errores amables', () {
    var failBook = true;

    Widget failingApp({bool failSeen = false}) => ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        speechServiceProvider.overrideWithValue(speech),
        bookProvider.overrideWith((ref, id) {
          if (failBook) throw StateError('detalle técnico secreto');
          return BookRepository(bundle: PlatformAssetBundle()).load(id);
        }),
        if (failSeen)
          progressRepositoryProvider.overrideWithValue(_FailingProgress(db)),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/level/v',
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

    setUp(() => failBook = true);

    testWidgets('si el libro falla: mensaje amable, sin la excepción', (
      tester,
    ) async {
      await pumpUntilText(tester, failingApp(), 'Algo no salió bien');
      expect(find.text('Algo no salió bien'), findsOneWidget);
      expect(find.textContaining('secreto'), findsNothing);
      expect(find.textContaining('No se pudo abrir'), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('Intentar otra vez vuelve a cargar y abre la lección', (
      tester,
    ) async {
      await pumpUntilText(tester, failingApp(), 'Algo no salió bien');
      failBook = false;
      await tester.tap(find.text('Intentar otra vez'));
      for (var i = 0; i < 60; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
        if (find.text('Algo no salió bien').evaluate().isEmpty &&
            find.byKey(const Key('lesson-bubble')).evaluate().isNotEmpty) {
          break;
        }
      }
      expect(find.text('Algo no salió bien'), findsNothing);
      expect(find.byKey(const Key('lesson-bubble')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('Volver al mapa lleva al mapa', (tester) async {
      await pumpUntilText(tester, failingApp(), 'Algo no salió bien');
      await tester.tap(find.text('Volver al mapa'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('MAPA'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('si falla leer los tutoriales no hay spinner infinito', (
      tester,
    ) async {
      failBook = false;
      await pumpUntilText(
        tester,
        failingApp(failSeen: true),
        'Algo no salió bien',
      );
      expect(find.text('Algo no salió bien'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('secreto'), findsNothing);
      await disposeApp(tester);
    });
  });

  testWidgets('un nivel inexistente muestra un aviso', (tester) async {
    await pumpUntilText(tester, app('zzz'), 'Nivel no encontrado');
    expect(find.text('Nivel no encontrado'), findsOneWidget);
    await disposeApp(tester);
  });
}
