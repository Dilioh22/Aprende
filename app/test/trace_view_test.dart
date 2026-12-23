import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_views.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/phrases.dart';

import 'trace_helper.dart';

class FakeSpeech implements SpeechService {
  final List<String> spoken = [];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

void main() {
  late FakeSpeech speech;
  late LessonHud hud;
  late int done;
  late int cheers;
  late int mistakes;

  setUp(() {
    speech = FakeSpeech();
    hud = LessonHud();
    done = cheers = mistakes = 0;
  });

  Future<void> pumpView(WidgetTester tester, TraceActivity activity) async {
    final book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TraceView(
            activity: activity,
            ctx: ActivityContext(
              book: book,
              level: book.niveles.firstWhere((l) => l.id == 'm'),
              speech: speech,
              hud: hud,
              onMistake: () => mistakes++,
              onDone: () => done++,
              onCheer: () => cheers++,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> listo(WidgetTester tester) async {
    await tester.tap(find.text('✔ Listo'));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  const withSentence = TraceActivity(text: 'ma', sentence: 'mamá ama el tomate');

  testWidgets('dice la instrucción y la sílaba; el altavoz la repite', (
    tester,
  ) async {
    await pumpView(tester, withSentence);
    expect(hud.message, kCopyIt);
    expect(speech.spoken, [kCopyIt]);
    await tester.pump(kCopyItWait);
    expect(speech.spoken, [kCopyIt, 'ma']);
    hud.onSpeak!();
    expect(speech.spoken.last, 'ma');
    await unmount(tester);
  });

  testWidgets('cada letra se celebra y al final se oye la frase completa', (
    tester,
  ) async {
    await pumpView(tester, withSentence);
    await tracePhrase(tester);
    expect(cheers, 2);
    await listo(tester);
    expect(speech.spoken, [kCopyIt, 'ma']);
    expect(hud.message, kWellDone);
    await tester.pump(kTracedWait);
    expect(speech.spoken.last, withSentence.sentence);
    expect(hud.message, withSentence.sentence);
    expect(done, 0);
    await tester.pump(kTraceSentenceWait);
    expect(done, 1);
    expect(mistakes, 0);
    await unmount(tester);
  });

  testWidgets('sin frase (vocales) termina tras decir lo trazado', (
    tester,
  ) async {
    await pumpView(tester, const TraceActivity(text: 'o'));
    await tracePhrase(tester);
    await listo(tester);
    await tester.pump(kTracedWait);
    expect(done, 1);
    expect(speech.spoken, [kCopyIt, 'o']);
    await unmount(tester);
  });

  testWidgets('Listo sin dibujar anima a seguir y no cuenta como error', (
    tester,
  ) async {
    await pumpView(tester, withSentence);
    await listo(tester);
    expect(hud.message, kTryAgain);
    expect(speech.spoken.last, kTryAgain);
    expect(mistakes, 0);
    expect(done, 0);
    await unmount(tester);
  });

  testWidgets('salir antes de la frase no deja temporizadores', (tester) async {
    await pumpView(tester, withSentence);
    await tracePhrase(tester);
    await listo(tester);
    await unmount(tester);
    await tester.pump(const Duration(seconds: 6));
    expect(done, 0);
    expect(speech.spoken, isNot(contains(withSentence.sentence)));
  });
}
