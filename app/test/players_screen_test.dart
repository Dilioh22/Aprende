import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/player_repository.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/players/players_screen.dart';

class _FakeSpeech implements SpeechService {
  final spoken = <String>[];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

void main() {
  late AppDatabase db;
  late _FakeSpeech speech;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    speech = _FakeSpeech();
  });
  tearDown(() => db.close());

  Widget app() {
    final router = GoRouter(
      initialLocation: '/players',
      routes: [
        GoRoute(
          path: '/inicio',
          builder: (_, _) => const Scaffold(body: Text('MAPA')),
        ),
        GoRoute(path: '/players', builder: (_, _) => const PlayersScreen()),
        GoRoute(
          path: '/areas/:player',
          builder: (_, s) =>
              Scaffold(body: Text('ÁREAS ${s.pathParameters['player']}')),
        ),
      ],
    );
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        speechServiceProvider.overrideWithValue(speech),
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (finder.evaluate().isNotEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> start(WidgetTester tester, Finder waitFor) async {
    tester.view
      ..physicalSize = const Size(800, 1600)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await pumpUntil(tester, waitFor);
  }

  // Drift deja un Timer(0) al cancelar sus streams; se vacía tras desmontar.
  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  testWidgets('sin jugadores pide el nombre y crea el jugador', (tester) async {
    await start(tester, find.text('¡Hola! ¿Cómo te llamas?'));
    expect(find.text('¡Hola! ¿Cómo te llamas?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Ana ');
    await tester.tap(find.text('¡Listo!'));
    // Al crear un perfil se eligen sus áreas; al cerrar queda el inicio.
    await pumpUntil(tester, find.textContaining('ÁREAS'));
    final rows = await tester.runAsync(() => db.select(db.players).get());
    expect(find.text('ÁREAS ${rows!.single.id}'), findsOneWidget);
    GoRouter.of(tester.element(find.textContaining('ÁREAS'))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('MAPA'), findsOneWidget);
    expect(rows, hasLength(1));
    expect(rows.single.name, 'Ana');
    expect(rows.single.avatar, 'lalo');
    await disposeApp(tester);
  });

  testWidgets('un nombre vacío muestra un aviso y no crea nada', (
    tester,
  ) async {
    await start(tester, find.text('¡Hola! ¿Cómo te llamas?'));

    await tester.tap(find.text('¡Listo!'));
    await pumpUntil(tester, find.textContaining('Escribe tu nombre'));

    expect(find.textContaining('Escribe tu nombre'), findsOneWidget);
    expect(find.text('MAPA'), findsNothing);
    final rows = await tester.runAsync(() => db.select(db.players).get());
    expect(rows, isEmpty);
    await disposeApp(tester);
  });

  testWidgets('si falla cargar los jugadores: mensaje amable', (tester) async {
    tester.view
      ..physicalSize = const Size(800, 1600)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          playersProvider.overrideWith(
            (ref) => Stream<List<Player>>.error(StateError('detalle secreto')),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/players',
            routes: [
              GoRoute(
                path: '/players',
                builder: (_, _) => const PlayersScreen(),
              ),
            ],
          ),
        ),
      ),
    );
    await pumpUntil(tester, find.text('Algo no salió bien'));
    expect(find.text('Algo no salió bien'), findsOneWidget);
    expect(find.textContaining('secreto'), findsNothing);
    expect(find.text('Intentar otra vez'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('se puede elegir otro avatar', (tester) async {
    await start(tester, find.text('¡Hola! ¿Cómo te llamas?'));

    await tester.enterText(find.byType(TextField), 'Beto');
    await tester.tap(find.text('🐱'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('¡Listo!'));
    await pumpUntil(tester, find.text('MAPA'));

    final rows = await tester.runAsync(() => db.select(db.players).get());
    expect(rows!.single.avatar, 'gato');
    await disposeApp(tester);
  });

  testWidgets('con varios jugadores pregunta quién juega', (tester) async {
    await tester.runAsync(() async {
      await db
          .into(db.players)
          .insert(
            PlayersCompanion.insert(name: 'Ana', avatar: 'lalo'),
          );
      await db
          .into(db.players)
          .insert(
            PlayersCompanion.insert(name: 'Beto', avatar: 'gato'),
          );
    });
    await start(tester, find.text('¿Quién juega?'));

    expect(find.text('¿Quién juega?'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Beto'), findsOneWidget);

    await tester.tap(find.text('Beto'));
    await pumpUntil(tester, find.text('MAPA'));
    expect(find.text('MAPA'), findsOneWidget);
    await disposeApp(tester);
  });

  Future<List<int>> seedTwo(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        final a = await db
            .into(db.players)
            .insert(
              PlayersCompanion.insert(name: 'Ana', avatar: 'lalo'),
            );
        final b = await db
            .into(db.players)
            .insert(
              PlayersCompanion.insert(name: 'Beto', avatar: 'gato'),
            );
        return [a, b];
      }))!;

  testWidgets('al abrir el formulario de nombre lo dice en voz alta', (
    tester,
  ) async {
    await start(tester, find.text('¡Hola! ¿Cómo te llamas?'));
    expect(speech.spoken, [kAskName]);
    await disposeApp(tester);
  });

  testWidgets('elegir un jugador lo recuerda para la próxima vez', (
    tester,
  ) async {
    final ids = await seedTwo(tester);
    await start(tester, find.text('¿Quién juega?'));
    await tester.tap(find.text('Beto'));
    await pumpUntil(tester, find.text('MAPA'));
    final saved = await tester.runAsync(
      () => PlayerRepository(db).savedActivePlayerId(),
    );
    expect(saved, ids[1]);
    await disposeApp(tester);
  });

  testWidgets('con un jugador activo se puede volver sin elegir', (
    tester,
  ) async {
    final ids = await seedTwo(tester);
    await tester.runAsync(
      () => PlayerRepository(db).saveActivePlayerId(ids[0]),
    );
    await start(tester, find.text('¿Quién juega?'));
    final handle = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel('Volver'), findsOneWidget);
    await tester.tap(find.text('Volver'));
    await pumpUntil(tester, find.text('MAPA'));
    expect(find.text('MAPA'), findsOneWidget);
    handle.dispose();
    await disposeApp(tester);
  });

  testWidgets('sin jugador activo no hay botón de volver al mapa', (
    tester,
  ) async {
    await seedTwo(tester);
    await start(tester, find.text('¿Quién juega?'));
    expect(find.text('Volver'), findsNothing);
    await disposeApp(tester);
  });
}
