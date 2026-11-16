import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';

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

  testWidgets('un nivel inexistente muestra un aviso', (tester) async {
    await pumpUntilText(tester, app('zzz'), 'Nivel no encontrado');
    expect(find.text('Nivel no encontrado'), findsOneWidget);
    await disposeApp(tester);
  });
}
