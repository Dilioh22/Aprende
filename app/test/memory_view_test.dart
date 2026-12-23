import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_views.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/phrases.dart';

class FakeSpeech implements SpeechService {
  final List<String> spoken = [];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

const _ma = MemoryPair(syllable: 'ma', word: 'mamá');
const _to = MemoryPair(syllable: 'to', word: 'toro');
const _sa = MemoryPair(syllable: 'sa', word: 'sapo');

// 0: ma, 1: mamá, 2: to, 3: toro, 4: sa, 5: sapo.
const _activity = MemoryActivity(
  cards: [
    MemoryCard(pair: _ma, isImage: false),
    MemoryCard(pair: _ma, isImage: true),
    MemoryCard(pair: _to, isImage: false),
    MemoryCard(pair: _to, isImage: true),
    MemoryCard(pair: _sa, isImage: false),
    MemoryCard(pair: _sa, isImage: true),
  ],
);

void main() {
  late FakeSpeech speech;
  late LessonHud hud;
  late int done;
  late int mistakes;

  setUp(() {
    speech = FakeSpeech();
    hud = LessonHud();
    done = 0;
    mistakes = 0;
  });

  Future<void> pumpView(WidgetTester tester, {double width = 286}) async {
    final book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
    tester.view
      ..physicalSize = Size(width, 500)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MemoryView(
              activity: _activity,
              ctx: ActivityContext(
                book: book,
                level: book.niveles.first,
                speech: speech,
                hud: hud,
                onMistake: () => mistakes++,
                onDone: () => done++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, int i) async {
    await tester.tap(find.byKey(Key('memory-$i')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  Finder label(String s) => find.bySemanticsLabel(s);

  testWidgets('empieza con todo tapado y dice la instrucción', (tester) async {
    await pumpView(tester);
    expect(speech.spoken, [kFindPairs]);
    expect(hud.message, kFindPairs);
    expect(find.text('ma'), findsNothing);
    expect(find.byType(WordImage), findsNothing);
    expect(find.byIcon(Icons.abc_rounded), findsNWidgets(3));
    expect(find.byIcon(Icons.image_rounded), findsNWidgets(3));
  });

  testWidgets('una pareja queda destapada; dos distintas se vuelven a tapar '
      'sin contar como fallo', (tester) async {
    await pumpView(tester);
    await tap(tester, 0);
    expect(speech.spoken.last, 'ma');
    expect(find.text('ma'), findsOneWidget);
    await tap(tester, 3);
    expect(speech.spoken.last, 'toro');
    expect(hud.message, kTryAgain);
    expect(find.byType(WordImage), findsOneWidget);
    await tester.pump(kMemoryPeek);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('ma'), findsNothing);
    expect(find.byType(WordImage), findsNothing);
    expect(hud.message, kFindPairs);

    await tap(tester, 1);
    await tap(tester, 0);
    expect(hud.message, kWellDone);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('ma'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));
    expect(mistakes, 0);
    expect(done, 0);
  });

  testWidgets('tocar una tercera carta tapa las dos anteriores enseguida', (
    tester,
  ) async {
    await pumpView(tester);
    await tap(tester, 0);
    await tap(tester, 2);
    await tap(tester, 4);
    expect(find.text('ma'), findsNothing);
    expect(find.text('to'), findsNothing);
    expect(find.text('sa'), findsOneWidget);
    // El temporizador de las anteriores no tapa la nueva.
    await tester.pump(kMemoryPeek * 2);
    expect(find.text('sa'), findsOneWidget);
    await tap(tester, 5);
    expect(hud.message, kWellDone);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('repetir la misma carta solo repite el sonido', (tester) async {
    await pumpView(tester);
    await tap(tester, 0);
    await tap(tester, 0);
    expect(speech.spoken.where((s) => s == 'ma'), hasLength(2));
    expect(find.text('ma'), findsOneWidget);
    expect(hud.message, kFindPairs);
  });

  testWidgets('con todas las parejas termina una sola vez', (tester) async {
    await pumpView(tester);
    for (var i = 0; i < 6; i++) {
      await tap(tester, i);
    }
    expect(done, 0);
    await tester.pump(kMemoryDoneDelay);
    expect(done, 1);
    await tap(tester, 0);
    await tester.pump(const Duration(seconds: 3));
    expect(done, 1);
  });

  testWidgets('salir con cartas abiertas no deja temporizadores', (
    tester,
  ) async {
    await pumpView(tester);
    await tap(tester, 0);
    await tap(tester, 3);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('en el teléfono chico las seis cartas caben y se pueden tocar', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpView(tester);
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 6; i++) {
      final r = tester.getRect(find.byKey(Key('memory-$i')));
      expect(r.width, greaterThanOrEqualTo(Tokens.minTouch));
      expect(r.right, lessThanOrEqualTo(286));
      expect(r.bottom, lessThanOrEqualTo(300));
    }
    expect(label('Carta 1, sílaba, tapada'), findsOneWidget);
    await tap(tester, 0);
    expect(label('Carta 1, sílaba ma'), findsOneWidget);
    // El dibujo no revela su palabra al lector de pantalla.
    await tap(tester, 1);
    expect(label('Carta 2, dibujo, con pareja'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    handle.dispose();
  });
}
