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

  /// Lo dicho en el instante en que la actividad avisó que terminó: desde ahí
  /// la lección cierra la vista y ya no se puede decir nada más.
  var spokenAtDone = <String>[];

  const mama = BuildWordActivity(word: 'mamá', syllables: ['ma', 'má']);
  const tomate = BuildWordActivity(
    word: 'tomate',
    syllables: ['to', 'ma', 'te'],
  );

  setUp(() {
    speech = FakeSpeech();
    hud = LessonHud();
    done = 0;
    mistakes = 0;
  });

  Future<void> pumpView(
    WidgetTester tester,
    BuildWordActivity activity, {
    bool scroll = true,
    bool disableAnimations = false,
  }) async {
    book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctx = ActivityContext(
      book: book,
      level: book.niveles.firstWhere((l) => l.id == 'm'),
      speech: speech,
      hud: hud,
      onMistake: () => mistakes++,
      onDone: () {
        done++;
        spokenAtDone = List.of(speech.spoken);
      },
    );
    final view = BuildWordView(activity: activity, ctx: ctx);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: disableAnimations),
          child: child!,
        ),
        home: Scaffold(
          body: scroll ? SingleChildScrollView(child: view) : view,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  Finder button(String label) => find.widgetWithText(OptionButton, label);
  OptionState stateOf(WidgetTester tester, String label) =>
      tester.widget<OptionButton>(button(label)).state;
  Finder slots() => find.byKey(const Key('build-slots'));

  /// Arrastra el botón [label] hasta [target] en varios pasos y lo suelta.
  Future<void> dragTo(WidgetTester tester, String label, Offset target) async {
    final start = tester.getCenter(button(label));
    final g = await tester.startGesture(start);
    await tester.pump();
    for (var k = 1; k <= 5; k++) {
      await g.moveTo(start + (target - start) * (k / 5));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Sílabas colocadas: textos del contenedor salvo el texto tenue.
  List<String> placedTexts(WidgetTester tester) => [
    for (final e
        in find.descendant(of: slots(), matching: find.byType(Text)).evaluate())
      if ((e.widget as Text).data != 'toca o arrastra')
        (e.widget as Text).data!,
  ];

  testWidgets('las 3 sílabas de tomate van en una sola fila en 360', (
    tester,
  ) async {
    await pumpView(tester, tomate, scroll: false);
    final tops = {
      for (final l in tomate.syllables)
        tester.getRect(find.widgetWithText(OptionButton, l)).top,
    };
    expect(tops, hasLength(1));
    await unmount(tester);
  });

  testWidgets('tocar sílabas en orden completa la palabra', (tester) async {
    await pumpView(tester, tomate);
    expect(hud.message, 'Ordena la palabra');
    expect(find.text('toca o arrastra'), findsOneWidget);
    for (var i = 0; i < tomate.syllables.length; i++) {
      final s = tomate.syllables[i];
      await tester.tap(button(s));
      await tester.pump(const Duration(milliseconds: 100));
      expect(stateOf(tester, s), OptionState.used);
      expect(placedTexts(tester), tomate.syllables.sublist(0, i + 1));
    }
    expect(find.text('toca o arrastra'), findsNothing);
    expect(find.text('⭐'), findsWidgets);
    expect(mistakes, 0);
    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 1900));
    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 400));
    expect(done, 1);
    await tester.pump(const Duration(milliseconds: 1500));
    await unmount(tester);
  });

  testWidgets('botones con colores 1 + j % 4 y dibujo con borde', (
    tester,
  ) async {
    await pumpView(tester, tomate);
    final buttons = tester
        .widgetList<OptionButton>(find.byType(OptionButton))
        .toList();
    expect(buttons, hasLength(3));
    for (var j = 0; j < buttons.length; j++) {
      expect(buttons[j].color, Tokens.optionColors[1 + j % 4]);
    }
    await unmount(tester);
  });

  testWidgets('arrastrar la sílaba correcta al contenedor la coloca', (
    tester,
  ) async {
    await pumpView(tester, mama);
    final first = mama.syllables.first;
    await dragTo(tester, first, tester.getCenter(slots()));
    expect(stateOf(tester, first), OptionState.used);
    expect(placedTexts(tester), [first]);
    expect(mistakes, 0);
    expect(speech.spoken, [kOrderWord, first]);
    await unmount(tester);
  });

  testWidgets('arrastrar fuera no coloca ni cuenta fallo', (tester) async {
    await pumpView(tester, mama);
    final slotsRect = tester.getRect(slots());
    final outside = Offset(20, slotsRect.top - 10);
    expect(slotsRect.contains(outside), isFalse);
    // Ni la sílaba esperada ni la que no lo es cuentan al soltar fuera.
    for (final s in [mama.syllables.first, mama.syllables.last]) {
      await dragTo(tester, s, outside);
      expect(stateOf(tester, s), OptionState.idle);
      expect(placedTexts(tester), isEmpty);
      expect(mistakes, 0);
      // La ficha vuelve y se puede tocar.
      expect(tester.getRect(button(s)).isEmpty, isFalse);
    }
    expect(find.text('toca o arrastra'), findsOneWidget);
    expect(speech.spoken, [kOrderWord]);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(done, 0);
    await unmount(tester);
  });

  testWidgets('sílaba incorrecta cuenta fallo y la esperada late', (
    tester,
  ) async {
    await pumpView(tester, mama);
    final expected = mama.syllables.first;
    final wrong = mama.syllables.last;
    await tester.tap(button(wrong));
    await tester.pump(const Duration(milliseconds: 50));
    expect(mistakes, 1);
    expect(stateOf(tester, wrong), OptionState.wrong);
    expect(stateOf(tester, expected), OptionState.hint);
    expect(placedTexts(tester), isEmpty);
    await tester.pump(const Duration(milliseconds: 500));
    expect(stateOf(tester, wrong), OptionState.idle);
    expect(stateOf(tester, expected), OptionState.hint);
    await unmount(tester);
  });

  testWidgets('acierto: mensaje amable en el globo al completar', (
    tester,
  ) async {
    await pumpView(tester, mama);
    for (final s in mama.syllables) {
      await tester.tap(button(s));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(hud.message, kWellDone);
    await tester.pump(const Duration(seconds: 2));
    await unmount(tester);
  });

  testWidgets('fallo: mensaje amable en el globo y en voz alta', (
    tester,
  ) async {
    await pumpView(tester, mama);
    await tester.tap(button(mama.syllables.last));
    await tester.pump(const Duration(milliseconds: 50));
    expect(hud.message, kTryAgain);
    expect(speech.spoken, contains(kTryAgain));
    await tester.pump(const Duration(milliseconds: 600));
    await unmount(tester);
  });

  testWidgets('arrastrar una sílaba incorrecta al contenedor cuenta un fallo', (
    tester,
  ) async {
    await pumpView(tester, mama);
    final wrong = mama.syllables.last;
    await dragTo(tester, wrong, tester.getCenter(slots()));
    expect(mistakes, 1);
    expect(stateOf(tester, wrong), OptionState.wrong);
    expect(stateOf(tester, mama.syllables.first), OptionState.hint);
    expect(placedTexts(tester), isEmpty);
    await tester.pump(const Duration(milliseconds: 600));
    await unmount(tester);
  });

  testWidgets('una sílaba usada ya no se arrastra ni se toca', (tester) async {
    await pumpView(tester, mama);
    final first = mama.syllables.first;
    await tester.tap(button(first));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(Draggable<int>), findsNWidgets(1));
    await dragTo(tester, first, tester.getCenter(slots()));
    expect(placedTexts(tester), [first]);
    expect(mistakes, 0);
    await unmount(tester);
  });

  testWidgets('dice cada sílaba al colocarla y la palabra al terminar', (
    tester,
  ) async {
    await pumpView(tester, tomate);
    expect(speech.spoken, [kOrderWord]);
    await tester.tap(button('to'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(speech.spoken, [kOrderWord, 'to']);
    await tester.tap(button('ma'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(button('te'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(speech.spoken, [kOrderWord, 'to', 'ma', 'te']);
    await tester.pump(const Duration(milliseconds: 950));
    expect(speech.spoken, [kOrderWord, 'to', 'ma', 'te', 'tomate']);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(done, 1);
    await unmount(tester);
  });

  testWidgets('la palabra completa se dice ANTES de avisar que terminó', (
    tester,
  ) async {
    await pumpView(tester, tomate);
    for (final s in tomate.syllables) {
      await tester.tap(button(s));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 5));
    expect(done, 1);
    expect(spokenAtDone.last, 'tomate');
    await unmount(tester);
  });

  testWidgets('desmontar antes de terminar cancela la palabra final', (
    tester,
  ) async {
    await pumpView(tester, mama);
    for (final s in mama.syllables) {
      await tester.tap(button(s));
      await tester.pump(const Duration(milliseconds: 10));
    }
    await unmount(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(speech.spoken, [kOrderWord, 'ma', 'má']);
    expect(done, 0);
  });

  testWidgets('sin animaciones no hay confeti', (tester) async {
    await pumpView(tester, mama, disableAnimations: true);
    for (final s in mama.syllables) {
      await tester.tap(button(s));
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(find.text('⭐'), findsNothing);
    await tester.pump(const Duration(milliseconds: 3000));
    expect(done, 1);
    await unmount(tester);
  });

  testWidgets('dice la instrucción y luego la palabra, una sola vez', (
    tester,
  ) async {
    await pumpView(tester, tomate);
    expect(speech.spoken, [kOrderWord]);
    await tester.pump(kOrderWordWait - const Duration(milliseconds: 500));
    expect(speech.spoken, [kOrderWord]);
    await tester.pump(const Duration(milliseconds: 500));
    expect(speech.spoken, [kOrderWord, 'tomate']);
    await tester.pump(const Duration(seconds: 10));
    expect(speech.spoken, [kOrderWord, 'tomate']);
    await unmount(tester);
  });

  testWidgets('si se sale antes de la espera no dice la palabra', (
    tester,
  ) async {
    await pumpView(tester, tomate);
    await unmount(tester);
    await tester.pump(kOrderWordWait * 2);
    expect(speech.spoken, [kOrderWord]);
  });

  testWidgets('si arma antes de la espera, no se corta con el objetivo', (
    tester,
  ) async {
    await pumpView(tester, mama);
    await tester.tap(button('ma'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(kOrderWordWait * 2);
    expect(speech.spoken, [kOrderWord, 'ma']);
    await unmount(tester);
  });

  testWidgets('tocar el dibujo dice la palabra', (tester) async {
    await pumpView(tester, mama);
    await tester.tap(find.byType(WordImage));
    await tester.pump(const Duration(milliseconds: 50));
    expect(speech.spoken, [kOrderWord, 'mamá']);
    expect(mistakes, 0);
    await unmount(tester);
  });

  testWidgets('no se desborda con 3 sílabas en 360x640', (tester) async {
    await pumpView(tester, tomate, scroll: false);
    expect(tester.takeException(), isNull);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(screen, const Size(360, 640));
    void check() {
      for (final s in tomate.syllables) {
        final rect = tester.getRect(button(s));
        expect(rect.left, greaterThanOrEqualTo(0), reason: s);
        expect(rect.right, lessThanOrEqualTo(360), reason: s);
        expect(rect.bottom, lessThanOrEqualTo(640), reason: s);
      }
      final slotsRect = tester.getRect(slots());
      expect(slotsRect.left, greaterThanOrEqualTo(0));
      expect(slotsRect.right, lessThanOrEqualTo(360));
      final content = tester.getRect(find.byType(Column).first);
      expect(content.top, greaterThanOrEqualTo(0));
      expect(content.bottom, lessThanOrEqualTo(640));
    }

    check();
    // Con las 3 fichas colocadas el contenedor también cabe.
    for (final s in tomate.syllables) {
      await tester.tap(button(s));
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(tester.takeException(), isNull);
    check();
    await tester.pump(const Duration(milliseconds: 1500));
    await unmount(tester);
  });
}
