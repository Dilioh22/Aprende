import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';
import 'package:silabilandia/core/mascot/player_mascot.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';

class _Speech implements SpeechService {
  final spoken = <String>[];
  @override
  Future<void> speak(String text) async => spoken.add(text);
  @override
  Future<void> stop() async {}
}

void main() {
  late AppDatabase db;
  late _Speech speech;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    speech = _Speech();
    await db
        .into(db.players)
        .insert(PlayersCompanion.insert(name: 'Jugador', avatar: 'lalo'));
  });
  tearDown(() => db.close());

  Widget app(String levelId) => ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      speechServiceProvider.overrideWithValue(speech),
      bookRepositoryProvider.overrideWithValue(
        BookRepository(bundle: PlatformAssetBundle()),
      ),
    ],
    child: MaterialApp(home: LessonScreen(levelId: levelId)),
  );

  Future<void> open(WidgetTester tester, String levelId) async {
    tester.view
      ..physicalSize = const Size(800, 1400)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(levelId));
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byKey(const Key('lesson-bubble')).evaluate().isNotEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  FiguraEstado estado(WidgetTester tester) =>
      tester.widget<LevelFigure>(find.byKey(const Key('lesson-figura'))).estado;

  testWidgets('el nivel M muestra su figura', (tester) async {
    await open(tester, 'm');
    // Una sola figura, a la izquierda del globo, en lugar del búho (también
    // en la tarjeta de tutorial).
    expect(find.text('¡Vamos!'), findsOneWidget);
    expect(find.byType(LevelFigure), findsOneWidget);
    expect(find.byType(PlayerMascot), findsNothing);
    expect(
      tester.getRect(find.byKey(const Key('lesson-figura'))).right,
      lessThan(tester.getRect(find.byKey(const Key('lesson-bubble'))).left),
    );
    await close(tester);
  });

  testWidgets('la pregunta de salir muestra la figura y no el búho', (
    tester,
  ) async {
    await open(tester, 'm');
    await tester.tap(find.bySemanticsLabel('Salir al mapa'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Seguir jugando'), findsOneWidget);
    expect(find.byType(LevelFigure), findsNWidgets(2));
    expect(find.byType(PlayerMascot), findsNothing);
    await close(tester);
  });

  testWidgets('la figura saluda al entrar y luego queda en reposo', (
    tester,
  ) async {
    await open(tester, 'm');
    expect(estado(tester), FiguraEstado.saludo);
    await tester.pump(const Duration(milliseconds: 2700));
    expect(estado(tester), FiguraEstado.reposo);
    await close(tester);
  });

  testWidgets('salir con el saludo en curso no deja temporizadores', (
    tester,
  ) async {
    await open(tester, 'm');
    expect(estado(tester), FiguraEstado.saludo);
    await close(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });
}
