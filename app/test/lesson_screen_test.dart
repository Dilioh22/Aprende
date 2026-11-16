import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/syllabifier.dart';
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

  /// Mensaje actual del globo del búho.
  String prompt() {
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

  testWidgets('juega un nivel completo y guarda el resultado', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpUntilText(tester, app('v'), 'Mira y escucha');

    var sawTutorials = 0;
    var sawConfetti = false;

    // "Jugador automático": resuelve cada actividad según su enunciado.
    for (var step = 0; step < 60; step++) {
      await tester
          .pump(); // Aplica el announce pendiente antes de leer el globo.
      if (find.text('⭐').evaluate().isNotEmpty) sawConfetti = true;
      if (find.text('¡Felicitaciones!').evaluate().isNotEmpty) break;

      // Tarjeta de tutorial (primera vez de cada tipo de actividad).
      if (find.text('¡Vamos!').evaluate().isNotEmpty) {
        sawTutorials++;
        await tapLabel(tester, '¡Vamos!');
        await settle(tester);
        continue;
      }
      final p = prompt();

      if (p == 'Mira y escucha') {
        await tapLabel(tester, 'Seguir ▶');
      } else if (p.startsWith('Toca la ') || p.startsWith('¡Muy bien!')) {
        // Aprende: va pidiendo un elemento tras otro.
        var guard = 0;
        while (prompt().startsWith('Toca la ') && guard++ < 30) {
          await tapLabel(tester, prompt().split(': ').last);
        }
        if (prompt().startsWith('¡Muy bien!')) {
          await tapLabel(tester, 'Practicar ▶');
        }
      } else if (p == 'Escucha y toca') {
        await tapLabel(tester, speech.last);
      } else if (p == '¿Cómo se llama?') {
        // La respuesta no se conoce desde fuera: se prueban las opciones.
        final labels = <String>[];
        for (final e in find.byType(Text).evaluate()) {
          final t = e.widget as Text;
          if (t.style?.fontSize == 28 && t.data != null) labels.add(t.data!);
        }
        for (final l in labels) {
          // Si la actividad ya se resolvió, las opciones viejas desaparecen.
          if (find.text(l).evaluate().isEmpty) break;
          await tapLabel(tester, l);
          await tester.pump(const Duration(milliseconds: 500));
        }
      } else if (p == 'Arma la palabra') {
        // Las casillas colocadas repiten el texto: se toca el botón sin usar.
        for (final s in syllabify(speech.last)) {
          final b = find.byWidgetPredicate(
            (w) =>
                w is OptionButton &&
                w.label == s &&
                w.state != OptionState.used,
          );
          await tester.ensureVisible(b.first);
          await tester.tap(b.first);
          await tester.pump(const Duration(milliseconds: 50));
        }
      } else if (p == 'Ordena la frase') {
        for (final w in speech.last.split(' ')) {
          await tapLabel(tester, w);
        }
      }
      await settle(tester);
    }

    expect(find.text('¡Felicitaciones!'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('lesson-bubble')),
        matching: find.text('¡Felicitaciones!'),
      ),
      findsOneWidget,
    );
    expect(find.byType(LaloMascot), findsOneWidget);
    expect(speech.spoken, contains('Felicitaciones'));

    final rows = await tester.runAsync(() => db.select(db.levelProgress).get());
    expect(rows, hasLength(1));
    expect(rows!.single.levelId, 'v');
    expect(rows.single.stars, inInclusiveRange(1, 3));
    expect(rows.single.bestPoints, greaterThan(0));

    // Un tutorial por cada tipo de actividad que apareció (5 en este nivel) y
    // quedan marcados como vistos.
    expect(sawTutorials, 5);
    final seen = await tester.runAsync(() => db.select(db.tutorialsSeen).get());
    expect(seen!.map((t) => t.activityType).toSet(), {
      'look',
      'learn',
      'syllable',
      'image',
      'build',
    });

    // Pantalla final: dibujo del nivel (JPG; el búho es SVG), sticker y botones.
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName.endsWith('.jpg'),
      ),
      findsOneWidget,
    );
    expect(find.text('¡Ganaste un sticker!'), findsOneWidget);
    expect(find.bySemanticsLabel('Repetir'), findsOneWidget);
    expect(find.bySemanticsLabel('Mapa'), findsOneWidget);
    expect(find.bySemanticsLabel('Siguiente'), findsOneWidget);

    // Confeti al aparecer la pantalla final, y desaparece solo.
    if (find.text('⭐').evaluate().isNotEmpty) sawConfetti = true;
    expect(sawConfetti, isTrue);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('⭐'), findsNothing);

    // Deja terminar la animación de las estrellas (retraso de 300 ms c/u).
    await tester.pump(const Duration(seconds: 2));
    await disposeApp(tester);
    handle.dispose();
  });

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
