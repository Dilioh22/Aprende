import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/activity_views.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/option_button.dart';

class FakeSpeech implements SpeechService {
  final List<String> spoken = [];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

void main() {
  late Book book;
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

  Future<void> pumpView(
    WidgetTester tester,
    Widget Function(ActivityContext ctx) build, {
    Size size = const Size(360, 640),
    double dpr = 1,
  }) async {
    book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('nacho'),
    ))!;
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    final ctx = ActivityContext(
      book: book,
      level: book.niveles.firstWhere((l) => l.id == 'm'),
      speech: speech,
      hud: hud,
      onMistake: () => mistakes++,
      onDone: () => done++,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: build(ctx))),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  OptionButton opt(WidgetTester tester, String label) =>
      tester.widget<OptionButton>(find.widgetWithText(OptionButton, label));

  const listen = SyllableListenActivity(
    syllable: 'ma',
    options: ['ma', 'me', 'mi', 'mo'],
  );
  const image = ImageToWordActivity(
    word: 'mamá',
    options: ['mamá', 'loma', 'gema'],
  );

  group('Escucha y toca', () {
    Future<void> pumpListen(WidgetTester t) {
      return pumpView(
        t,
        (ctx) => SyllableListenView(activity: listen, ctx: ctx),
      );
    }

    testWidgets('opciones con colores distintos', (tester) async {
      await pumpListen(tester);
      expect(find.text('👂'), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        expect(opt(tester, listen.options[i]).color, Tokens.optionColors[i % 5]);
      }
      expect(hud.message, 'Escucha y toca');
      expect(speech.spoken, ['ma']);
      hud.onSpeak!();
      expect(speech.spoken, ['ma', 'ma']);
      await unmount(tester);
    });

    testWidgets('acierto: pop, confeti y avanza a 900 ms', (tester) async {
      await pumpListen(tester);
      await tester.tap(find.text('ma'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(opt(tester, 'ma').state, OptionState.right);
      expect(find.text('⭐'), findsWidgets);
      expect(speech.spoken, contains('muy bien'));
      expect(done, 0);
      await tester.pump(const Duration(milliseconds: 700));
      expect(done, 0);
      await tester.pump(const Duration(milliseconds: 150));
      expect(done, 1);
      await tester.tap(find.text('me'), warnIfMissed: false);
      expect(mistakes, 0);
      await tester.pump(const Duration(milliseconds: 1500));
      await unmount(tester);
    });

    testWidgets('fallo: wrong, cuenta fallo y el correcto late', (tester) async {
      await pumpListen(tester);
      await tester.tap(find.text('me'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(mistakes, 1);
      expect(opt(tester, 'me').state, OptionState.wrong);
      expect(opt(tester, 'ma').state, OptionState.hint);
      await tester.pump(const Duration(milliseconds: 500));
      expect(opt(tester, 'me').state, OptionState.idle);
      expect(opt(tester, 'ma').state, OptionState.hint);
      await tester.tap(find.text('ma'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(opt(tester, 'ma').state, OptionState.right);
      await tester.tap(find.text('mi'), warnIfMissed: false);
      expect(mistakes, 1);
      await tester.pump(const Duration(milliseconds: 1500));
      expect(done, 1);
      await unmount(tester);
    });

    testWidgets('no se desborda en 360x640', (tester) async {
      await pumpView(
        tester,
        (ctx) => SyllableListenView(activity: listen, ctx: ctx),
        size: const Size(720, 1280),
        dpr: 2,
      );
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });

  group('Imagen a palabra', () {
    Future<void> pumpImage(WidgetTester t, [ImageToWordActivity? a]) {
      return pumpView(
        t,
        (ctx) => ImageToWordView(activity: a ?? image, ctx: ctx),
      );
    }

    testWidgets('opciones con colores distintos', (tester) async {
      await pumpImage(tester);
      for (var i = 0; i < 3; i++) {
        expect(opt(tester, image.options[i]).color, Tokens.optionColors[i % 5]);
      }
      expect(hud.message, '¿Cómo se llama?');
      expect(speech.spoken, isEmpty);
      hud.onSpeak!();
      expect(speech.spoken, ['¿Cómo se llama?']);
      await unmount(tester);
    });

    testWidgets('Imagen: tocar el dibujo dice la palabra', (tester) async {
      await pumpImage(tester);
      await tester.tap(find.byType(WordImage));
      await tester.pump(const Duration(milliseconds: 50));
      expect(speech.spoken, ['mamá']);
      expect(mistakes, 0);
      await unmount(tester);
    });

    testWidgets('acierto: pop, confeti y avanza a 900 ms', (tester) async {
      await pumpImage(tester);
      await tester.tap(find.text('mamá'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(opt(tester, 'mamá').state, OptionState.right);
      expect(find.text('⭐'), findsWidgets);
      expect(speech.spoken, ['mamá']);
      await tester.pump(const Duration(milliseconds: 700));
      expect(done, 0);
      await tester.pump(const Duration(milliseconds: 150));
      expect(done, 1);
      await tester.pump(const Duration(milliseconds: 1500));
      await unmount(tester);
    });

    testWidgets('fallo: wrong, cuenta fallo y el correcto late', (tester) async {
      await pumpImage(tester);
      await tester.tap(find.text('loma'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(mistakes, 1);
      expect(opt(tester, 'loma').state, OptionState.wrong);
      expect(opt(tester, 'mamá').state, OptionState.hint);
      await tester.pump(const Duration(milliseconds: 500));
      expect(opt(tester, 'loma').state, OptionState.idle);
      expect(opt(tester, 'mamá').state, OptionState.hint);
      await unmount(tester);
    });

    testWidgets('no se desborda en 360x640', (tester) async {
      const long = ImageToWordActivity(
        word: 'bicicleta',
        options: ['bicicleta', 'mariposa', 'refrigerador'],
      );
      await pumpView(
        tester,
        (ctx) => ImageToWordView(activity: long, ctx: ctx),
        size: const Size(720, 1280),
        dpr: 2,
      );
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });
}
