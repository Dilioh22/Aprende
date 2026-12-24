import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/speech/voice_recorder.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_views.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/phrases.dart';

import 'fake_voice_recorder.dart';

class FakeSpeech implements SpeechService {
  final List<String> spoken = [];
  int stops = 0;

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async => stops++;
}

void main() {
  late FakeSpeech speech;
  late FakeVoiceRecorder recorder;
  late LessonHud hud;
  late int done;
  late int mistakes;

  setUpAll(() async {
    final loader = FontLoader(kAppFontFamily)
      ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
    await loader.load();
  });

  setUp(() {
    speech = FakeSpeech();
    recorder = FakeVoiceRecorder();
    hud = LessonHud();
    done = 0;
    mistakes = 0;
  });

  Future<void> pumpView(WidgetTester tester, {double scale = 1}) async {
    final book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
    tester.view
      ..physicalSize = const Size(286, 500)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [voiceRecorderProvider.overrideWithValue(recorder)],
        child: MaterialApp(
          theme: buildTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: RepeatView(
                activity: const RepeatActivity(syllable: 'ma'),
                ctx: ActivityContext(
                  book: book,
                  level: book.niveles.firstWhere((l) => l.id == 'm'),
                  speech: speech,
                  hud: hud,
                  onMistake: () => mistakes++,
                  onDone: () => done++,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tapMic(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('repeat-mic')));
    await tester.pump();
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('dice la instrucción y luego la sílaba', (tester) async {
    await pumpView(tester);
    expect(speech.spoken, [kListenRepeat]);
    expect(hud.message, kListenRepeat);
    await tester.pump(kListenRepeatWait);
    expect(speech.spoken, [kListenRepeat, 'ma']);
    // Sin tocar el botón no se usa el micrófono.
    expect(recorder.calls, isEmpty);
    await close(tester);
  });

  testWidgets('graba, y suenan la sílaba del juego y después la del niño', (
    tester,
  ) async {
    await pumpView(tester);
    await tapMic(tester);
    expect(recorder.calls, ['start']);
    expect(speech.stops, greaterThan(0), reason: 'no se graba la voz del juego');
    expect(hud.message, kListeningToYou);
    recorder.levels.add(0.8);
    await tester.pump(kMinRecording);

    await tapMic(tester);
    expect(recorder.calls, ['start', 'stop']);
    expect(hud.message, kCompareVoices);
    // La instrucción cancelada no llegó a decir la sílaba: esta es la única.
    expect(speech.spoken, [kListenRepeat, 'ma']);
    await tester.pump(kSyllableWait);
    expect(recorder.calls, ['start', 'stop', 'play']);

    recorder.finishPlaying();
    await tester.pump();
    await tester.tap(find.byKey(const Key('repeat-child')));
    await tester.pump();
    expect(recorder.calls.last, 'play');
    await tester.tap(find.byKey(const Key('repeat-model')));
    await tester.pump();
    expect(speech.spoken.last, 'ma');

    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Seguir ▶'));
    await tester.pump(const Duration(milliseconds: 10));
    expect(done, 1);
    expect(mistakes, 0);
    await close(tester);
  });

  testWidgets('un doble toque no corta la grabación; se detiene sola', (
    tester,
  ) async {
    await pumpView(tester);
    await tapMic(tester);
    await tapMic(tester);
    expect(recorder.calls, ['start']);
    await tester.pump(kMaxRecording);
    await tester.pump();
    expect(recorder.calls, ['start', 'stop']);
    await close(tester);
  });

  testWidgets('sin permiso avisa al adulto y deja seguir', (tester) async {
    recorder.micAllowed = false;
    await pumpView(tester);
    await tapMic(tester);
    expect(find.text(kMicOff), findsOneWidget);
    expect(find.text('Seguir ▶'), findsNothing);
    await tester.ensureVisible(find.text('Saltar ▶'));
    await tester.tap(find.text('Saltar ▶'));
    await tester.pump(const Duration(milliseconds: 10));
    expect(done, 1);
    await close(tester);
  });

  testWidgets('si no quedó grabación, invita a probar otra vez', (
    tester,
  ) async {
    recorder.savesTake = false;
    await pumpView(tester);
    await tapMic(tester);
    await tester.pump(kMaxRecording);
    await tester.pump();
    expect(hud.message, kTryAgain);
    expect(find.text('Saltar ▶'), findsOneWidget);
    expect(mistakes, 0);
    await close(tester);
  });

  testWidgets('al salir se borra la grabación, también si aún grababa', (
    tester,
  ) async {
    await pumpView(tester);
    await tapMic(tester);
    await close(tester);
    expect(recorder.calls, ['start', 'discard']);
  });

  testWidgets('en segundo plano deja de grabar', (tester) async {
    await pumpView(tester);
    await tapMic(tester);
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    expect(recorder.calls, ['start', 'discard']);
    [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump(kMaxRecording);
    expect(recorder.calls, ['start', 'discard']);
    expect(find.text('Saltar ▶'), findsOneWidget);
    await close(tester);
  });

  testWidgets('con letra grande nada se desborda', (tester) async {
    recorder.micAllowed = false;
    await pumpView(tester, scale: 2);
    await tapMic(tester);
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}
