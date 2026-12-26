import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/player_repository.dart';
import 'package:silabilandia/data/progress_repository.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/data/settings_repository.dart';
import 'package:silabilandia/domain/scoring.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';
import 'package:silabilandia/features/lesson/syllable_listen_view.dart';
import 'package:silabilandia/features/parents/parents_screen.dart';
import 'package:silabilandia/features/players/players_screen.dart';

class _FakeSpeech implements SpeechService {
  @override
  Future<void> speak(String text) async {}

  @override
  Future<void> stop() async {}
}

void main() {
  late AppDatabase db;
  late PlayerRepository players;
  late ProgressRepository progress;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    players = PlayerRepository(db);
    progress = ProgressRepository(db);
  });
  tearDown(() => db.close());

  Widget app(String location) => ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      speechServiceProvider.overrideWithValue(_FakeSpeech()),
      bookRepositoryProvider.overrideWithValue(
        BookRepository(bundle: PlatformAssetBundle()),
      ),
    ],
    child: MaterialApp.router(
      theme: buildTheme(),
      routerConfig: GoRouter(
        initialLocation: location,
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('MAPA')),
          GoRoute(path: '/players', builder: (_, _) => const PlayersScreen()),
          GoRoute(path: '/parents', builder: (_, _) => const ParentsScreen()),
          GoRoute(
            path: '/level/:id',
            builder: (_, s) => LessonScreen(levelId: s.pathParameters['id']!),
          ),
        ],
      ),
    ),
  );

  Future<void> until(WidgetTester tester, Finder f) async {
    for (var i = 0; i < 80 && f.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(f, findsWidgets);
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> open(WidgetTester tester, String location, Finder f) async {
    tester.view
      ..physicalSize = const Size(800, 3200)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(location));
    await until(tester, f);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  Future<void> passGate(WidgetTester tester, Finder f) async {
    final q = tester.widget<Text>(find.textContaining('¿Cuánto es')).data!;
    final n = RegExp(r'\d+').allMatches(q).map((m) => int.parse(m[0]!));
    await tester.enterText(find.byType(TextField), '${n.first * n.last}');
    await tester.tap(find.text('Entrar'));
    await until(tester, f);
  }

  Future<void> answer(int player, String syllable, List<bool> results) async {
    for (final ok in results) {
      await progress.recordAttempt(
        playerId: player,
        bookId: 'silabilandia',
        levelId: 'm',
        activityType: 'syllable',
        itemId: syllable,
        correct: ok,
        millis: 900,
      );
    }
  }

  testWidgets('hay que responder la cuenta para entrar', (tester) async {
    await tester.runAsync(() => players.create(name: 'Ana', avatar: 'gato'));
    await open(tester, '/parents', find.text('Entrar'));
    await tester.enterText(find.byType(TextField), '1');
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    expect(find.textContaining('No es correcto'), findsOneWidget);
    expect(find.text('Tipo de letra'), findsNothing);
    await passGate(tester, find.text('Tipo de letra'));
    expect(find.textContaining('Todavía no hay datos'), findsOneWidget);
    await close(tester);
  });

  testWidgets('muestra lo que cuesta y lo que domina cada niño', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final ana = await players.create(name: 'Ana', avatar: 'gato');
      await players.create(name: 'Beto', avatar: 'rana');
      await players.saveActivePlayerId(ana);
      await answer(ana, 'ma', [false, true, false]);
      await answer(ana, 'me', [true, true, true]);
      await answer(ana, 'mi', [true]);
      await progress.recordLevelResult(
        playerId: ana,
        bookId: 'silabilandia',
        levelId: 'm',
        result: const LevelResult(stars: 2, points: 60, mistakes: 3),
      );
    });
    await open(tester, '/parents', find.text('Entrar'));
    await passGate(tester, find.text('Le cuestan (1)'));
    expect(find.text('ma  1 de 3'), findsOneWidget);
    expect(find.text('Domina (1)'), findsOneWidget);
    expect(find.text('En práctica (1)'), findsOneWidget);
    expect(find.textContaining('1 de 45 niveles'), findsOneWidget);
    expect(find.textContaining('2 de 135 estrellas'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '🐸 Beto'));
    await until(tester, find.textContaining('Todavía no hay datos'));
    expect(find.textContaining('0 de 45 niveles'), findsOneWidget);
    await close(tester);
  });

  testWidgets('elegir la letra la guarda para ese niño', (tester) async {
    final ana = (await tester.runAsync(
      () => players.create(name: 'Ana', avatar: 'gato'),
    ))!;
    await open(tester, '/parents', find.text('Entrar'));
    await passGate(tester, find.text('Cursiva'));
    await tester.ensureVisible(find.text('Cursiva'));
    await tester.pump();
    await tester.tap(find.text('Cursiva'));
    await tester.pump();
    final saved = await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return SettingsRepository(db).watchLetterStyle(ana).first;
    });
    expect(saved, LetterStyle.cursive);
    await close(tester);
  });

  testWidgets('borrar pide confirmar y no deja al borrado como jugador', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final ana = await players.create(name: 'Ana', avatar: 'gato');
      await players.create(name: 'Beto', avatar: 'rana');
      await players.saveActivePlayerId(ana);
    });
    await open(tester, '/parents', find.text('Entrar'));
    await passGate(tester, find.text('Borrar el perfil de Ana'));
    await tester.ensureVisible(find.text('Borrar el perfil de Ana'));
    await tester.pump();
    await tester.tap(find.text('Borrar el perfil de Ana'));
    await until(tester, find.text('Cancelar'));
    await tester.tap(find.text('Cancelar'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Borrar el perfil de Ana'), findsOneWidget);

    await tester.tap(find.text('Borrar el perfil de Ana'));
    await until(tester, find.text('Borrar perfil'));
    await tester.tap(find.text('Borrar perfil'));
    await until(tester, find.text('Borrar el perfil de Beto'));
    final left = await tester.runAsync(() => db.select(db.players).get());
    expect(left!.single.name, 'Beto');
    expect(
      await tester.runAsync(players.savedActivePlayerId),
      isNull,
    );
    await close(tester);
  });

  testWidgets('con tres perfiles no se ofrece crear otro', (tester) async {
    await tester.runAsync(() async {
      for (final n in ['Ana', 'Beto', 'Caro']) {
        await players.create(name: n, avatar: 'lalo');
      }
    });
    await open(tester, '/players', find.text('¿Quién juega?'));
    expect(find.text('＋ Nuevo jugador'), findsNothing);
    await tester.tap(find.text('Para padres'));
    await until(tester, find.text('Entrar'));
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await until(tester, find.text('¿Quién juega?'));
    await close(tester);
  });

  testWidgets('la lección guarda solo la primera respuesta de cada sílaba y '
      'muestra la letra elegida', (tester) async {
    await tester.runAsync(() async {
      final ana = await players.create(name: 'Ana', avatar: 'gato');
      await SettingsRepository(db).saveLetterStyle(ana, LetterStyle.upper);
      for (final t in ['look', 'learn', 'syllable']) {
        await progress.markTutorialSeen(ana, t);
      }
    });
    await open(tester, '/level/m', find.text('Seguir ▶'));
    await tester.tap(find.text('Seguir ▶'));
    await tester.pump(const Duration(milliseconds: 300));
    // Aprende: se toca lo que pide el globo hasta terminar.
    expect(find.text('MA'), findsWidgets);
    expect(find.text('ma'), findsNothing);
    for (var i = 0; i < 40; i++) {
      final practice = tester.widget<Opacity>(
        find.byKey(const Key('practicar-opacity')),
      );
      if (practice.opacity == 1) break;
      final bubble = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byKey(const Key('lesson-bubble')),
              matching: find.byType(Text),
            ),
          )
          .map((t) => t.data ?? t.textSpan!.toPlainText())
          .firstWhere((t) => t.contains(': '), orElse: () => '');
      if (bubble.isNotEmpty) {
        final kind = bubble.contains('sílaba') ? 'syl' : 'word';
        final target = bubble.split(': ').last.toLowerCase();
        await tester.tap(find.byKey(Key('$kind-$target')));
      }
      await tester.pump(const Duration(milliseconds: 1200));
    }
    await tester.tap(find.text('Practicar ▶'));
    await tester.pump(const Duration(milliseconds: 300));
    final view = tester.widget<SyllableListenView>(
      find.byType(SyllableListenView),
    );
    final target = view.activity.syllable;
    final bad = view.activity.options.firstWhere((o) => o != target);
    await tester.tap(find.text(bad.toUpperCase()));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.tap(find.text(target.toUpperCase()));
    await tester.pump(const Duration(milliseconds: 100));
    final rows = await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      return db.select(db.attempts).get();
    });
    expect(rows!.single.itemId, target);
    expect(rows.single.correct, isFalse);
    expect(rows.single.activityType, 'syllable');
    await close(tester);
    await tester.pump(const Duration(seconds: 5));
  });
}
