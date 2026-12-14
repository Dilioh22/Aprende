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
import 'package:silabilandia/features/lesson/phrases.dart';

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

  /// Sin scroll: cada botón cabe en 360 px lógicos, su texto no se parte en
  /// varias líneas y el contenido cabe en 640 px de alto.
  void expectFits(WidgetTester tester, List<String> labels) {
    expect(tester.takeException(), isNull);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(screen, const Size(360, 640));
    for (final label in labels) {
      final button = find.widgetWithText(OptionButton, label);
      final rect = tester.getRect(button);
      expect(rect.left, greaterThanOrEqualTo(0), reason: label);
      expect(rect.right, lessThanOrEqualTo(360), reason: label);
      final text = tester.widget<OptionButton>(button).fontSize;
      final textSize = tester.getSize(
        find.descendant(of: button, matching: find.text(label)),
      );
      expect(textSize.height, lessThan(text * 1.6), reason: '$label en 1 línea');
    }
    final content = tester.getRect(find.byType(Column).first);
    expect(content.bottom, lessThanOrEqualTo(640));
    expect(content.top, greaterThanOrEqualTo(0));
  }

  Future<void> pumpView(
    WidgetTester tester,
    Widget Function(ActivityContext ctx) build, {
    Size size = const Size(360, 640),
    double dpr = 1,
    bool scroll = true,
  }) async {
    book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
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
        home: Scaffold(
          body: scroll
              ? SingleChildScrollView(child: build(ctx))
              : build(ctx),
        ),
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
      expect(find.byIcon(Icons.hearing_rounded), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        expect(opt(tester, listen.options[i]).color, Tokens.optionColors[i % 5]);
      }
      expect(hud.message, 'Escucha y toca la sílaba correcta');
      expect(speech.spoken, [kListenTapSyllable]);
      await tester.pump(kListenTapSyllableWait);
      expect(speech.spoken, [kListenTapSyllable, 'ma']);
      hud.onSpeak!();
      expect(speech.spoken, [kListenTapSyllable, 'ma', 'ma']);
      await unmount(tester);
    });

    testWidgets('dice la instrucción y luego la sílaba, una sola vez', (
      tester,
    ) async {
      await pumpListen(tester);
      expect(speech.spoken, [kListenTapSyllable]);
      await tester.pump(kListenTapSyllableWait - const Duration(seconds: 1));
      expect(speech.spoken, [kListenTapSyllable]);
      await tester.pump(const Duration(seconds: 1));
      expect(speech.spoken, [kListenTapSyllable, 'ma']);
      await tester.pump(const Duration(seconds: 10));
      expect(speech.spoken, [kListenTapSyllable, 'ma']);
      await unmount(tester);
    });

    testWidgets('si se sale antes de la espera no dice la sílaba', (
      tester,
    ) async {
      await pumpListen(tester);
      await unmount(tester);
      await tester.pump(kListenTapSyllableWait * 2);
      expect(speech.spoken, [kListenTapSyllable]);
    });

    testWidgets('si el niño toca antes de la espera, no se corta su respuesta', (
      tester,
    ) async {
      await pumpListen(tester);
      await tester.tap(find.widgetWithText(OptionButton, 'ma'));
      await tester.pump();
      await tester.pump(kListenTapSyllableWait * 2);
      expect(speech.spoken, [kListenTapSyllable, 'muy bien']);
      await unmount(tester);
    });

    testWidgets('la oreja es un botón que repite la sílaba', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpListen(tester);
      expect(find.bySemanticsLabel('Escuchar otra vez'), findsOneWidget);
      expect(speech.spoken, [kListenTapSyllable]);
      await tester.tap(find.byIcon(Icons.hearing_rounded));
      await tester.pump();
      expect(speech.spoken, [kListenTapSyllable, 'ma']);
      await unmount(tester);
      handle.dispose();
    });

    testWidgets('las 4 opciones van en una sola fila en 360 de ancho', (
      tester,
    ) async {
      // La fuente de prueba (Ahem) mide cada letra como el cuerpo completo:
      // en 360 dp las 4 sílabas de 36 pt no caben en una fila (tampoco con
      // Roboto), así que se acomodan 2 y 2, nunca una por fila.
      await pumpView(
        tester,
        (ctx) => SyllableListenView(activity: listen, ctx: ctx),
        scroll: false,
      );
      final tops = {
        for (final l in listen.options)
          tester.getRect(find.widgetWithText(OptionButton, l)).top,
      };
      expect(tops.length, lessThanOrEqualTo(2));
      for (final l in listen.options) {
        expect(
          tester.getSize(find.widgetWithText(OptionButton, l)).width,
          lessThan(180),
          reason: l,
        );
      }
      await unmount(tester);
    });

    testWidgets('con ancho de sobra las 4 opciones van en una fila', (
      tester,
    ) async {
      await pumpView(
        tester,
        (ctx) => SyllableListenView(activity: listen, ctx: ctx),
        size: const Size(628, 640),
        scroll: false,
      );
      final tops = {
        for (final l in listen.options)
          tester.getRect(find.widgetWithText(OptionButton, l)).top,
      };
      expect(tops, hasLength(1));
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

    testWidgets('acierto: mensaje amable en el globo', (tester) async {
      await pumpListen(tester);
      await tester.tap(find.text('ma'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(hud.message, kWellDone);
      await tester.pump(const Duration(milliseconds: 1500));
      await unmount(tester);
    });

    testWidgets('fallo: mensaje amable en el globo y en voz alta', (
      tester,
    ) async {
      await pumpListen(tester);
      await tester.tap(find.text('me'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(hud.message, kTryAgain);
      expect(speech.spoken, contains(kTryAgain));
      await tester.pump(const Duration(milliseconds: 600));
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


    testWidgets('no se desborda en 360x640 con 4 opciones', (tester) async {
      await pumpView(
        tester,
        (ctx) => SyllableListenView(activity: listen, ctx: ctx),
        size: const Size(720, 1280),
        dpr: 2,
        scroll: false,
      );
      expectFits(tester, listen.options);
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

    testWidgets('fallo: mensaje amable en el globo y en voz alta', (
      tester,
    ) async {
      await pumpImage(tester);
      await tester.tap(find.text('loma'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(hud.message, kTryAgain);
      expect(speech.spoken, contains(kTryAgain));
      await tester.pump(const Duration(milliseconds: 600));
      await unmount(tester);
    });

    testWidgets('acierto: mensaje amable en el globo', (tester) async {
      await pumpImage(tester);
      await tester.tap(find.text('mamá'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(hud.message, kWellDone);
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


    for (final long in ['bicicleta', 'esternocleidomastoideo']) {
      testWidgets('no se desborda en 360x640 ($long)', (tester) async {
        final a = ImageToWordActivity(
          word: long,
          options: [long, 'mariposa', 'refrigerador'],
        );
        await pumpView(
          tester,
          (ctx) => ImageToWordView(activity: a, ctx: ctx),
          size: const Size(720, 1280),
          dpr: 2,
          scroll: false,
        );
        expectFits(tester, a.options);
        await unmount(tester);
      });
    }
  });
}
