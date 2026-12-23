import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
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
import 'package:silabilandia/features/lesson/trace_pad.dart';

import 'trace_helper.dart';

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

  const traced = OrderSentenceActivity(sentence: 'mi oso me ama', trace: true);
  const plain = OrderSentenceActivity(sentence: 'mi oso me ama', trace: false);

  setUp(() {
    speech = FakeSpeech();
    hud = LessonHud();
    done = 0;
    mistakes = 0;
  });

  Future<void> pumpView(
    WidgetTester tester,
    OrderSentenceActivity activity, {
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
    final view = OrderSentenceView(activity: activity, ctx: ctx);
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

  /// Botones de respuesta con ese texto, aún sin usar (con palabras
  /// repetidas puede haber varios: el orden del mezclado es aleatorio).
  Finder fresh(String label) => find.byWidgetPredicate(
    (w) => w is OptionButton && w.label == label && w.state != OptionState.used,
  );
  Finder slots() => find.byKey(const Key('order-slots'));
  Finder minis() => find.byType(WordImage);

  List<OptionButton> chips(WidgetTester tester) =>
      tester.widgetList<OptionButton>(find.byType(OptionButton)).toList();

  List<String> placedTexts(WidgetTester tester) => [
    for (final e
        in find.descendant(of: slots(), matching: find.byType(Text)).evaluate())
      if ((e.widget as Text).data != 'toca en orden') (e.widget as Text).data!,
  ];

  Future<void> tapWord(WidgetTester tester, String w) async {
    await tester.tap(fresh(w).first);
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> placeAll(WidgetTester tester, List<String> words) async {
    for (final w in words) {
      await tapWord(tester, w);
    }
  }

  testWidgets('las 4 palabras se acomodan en a lo sumo 2 filas', (
    tester,
  ) async {
    await pumpView(tester, plain, scroll: false);
    final tops = {
      for (final e in find.byType(OptionButton).evaluate())
        tester.getRect(find.byWidget(e.widget)).top,
    };
    expect(find.byType(OptionButton), findsNWidgets(4));
    expect(tops.length, lessThanOrEqualTo(2));
    await unmount(tester);
  });

  testWidgets('muestra hasta 3 mini-dibujos y al tocarlos dice la palabra', (
    tester,
  ) async {
    // 4 palabras con dibujo, una repetida: se ven 3, sin repetir.
    const act = OrderSentenceActivity(
      sentence: 'mamá papá mamá sapo loma',
      trace: false,
    );
    await pumpView(tester, act);
    expect(minis(), findsNWidgets(3));
    for (final e in minis().evaluate()) {
      final img = e.widget as WordImage;
      expect(img.size, 86);
      expect(img.borderColor, const Color(0xFFFFE08A));
      expect(img.borderWidth, 3);
    }
    final shown = [
      for (final e in minis().evaluate()) (e.widget as WordImage).word,
    ];
    expect(shown, ['mamá', 'papá', 'sapo']);
    expect(find.text('📖'), findsNothing);
    speech.spoken.clear();
    await tester.tap(minis().at(1));
    await tester.pump(const Duration(milliseconds: 50));
    expect(speech.spoken, ['papá']);
    expect(mistakes, 0);
    await unmount(tester);
  });

  testWidgets('sin trazado, la frase completa se dice ANTES de avisar que terminó', (
    tester,
  ) async {
    await pumpView(tester, plain);
    for (final w in plain.words) {
      await tapWord(tester, w);
    }
    await tester.pump(const Duration(seconds: 6));
    expect(done, 1);
    expect(spokenAtDone.last, plain.sentence);
    await unmount(tester);
  });

  testWidgets('dice la instrucción y luego la frase, una sola vez', (
    tester,
  ) async {
    await pumpView(tester, traced);
    expect(speech.spoken, [kListenOrderSentence]);
    await tester.pump(kListenOrderSentenceWait - const Duration(milliseconds: 500));
    expect(speech.spoken, [kListenOrderSentence]);
    await tester.pump(const Duration(milliseconds: 500));
    expect(speech.spoken, [kListenOrderSentence, traced.sentence]);
    await tester.pump(const Duration(seconds: 10));
    expect(speech.spoken, [kListenOrderSentence, traced.sentence]);
    await unmount(tester);
  });

  testWidgets('si se sale antes de la espera no dice la frase', (
    tester,
  ) async {
    await pumpView(tester, traced);
    await unmount(tester);
    await tester.pump(kListenOrderSentenceWait * 2);
    expect(speech.spoken, [kListenOrderSentence]);
  });

  testWidgets('si ordena antes de la espera, no se corta con la frase', (
    tester,
  ) async {
    await pumpView(tester, traced);
    await tapWord(tester, traced.words.first);
    await tester.pump(kListenOrderSentenceWait * 2);
    expect(speech.spoken, [kListenOrderSentence, traced.words.first]);
    await unmount(tester);
  });

  testWidgets('sin ninguna palabra con dibujo muestra 📖', (tester) async {
    const act = OrderSentenceActivity(sentence: 'mi me y', trace: false);
    await pumpView(tester, act);
    expect(minis(), findsNothing);
    final book = tester.widget<Text>(find.text('📖'));
    expect(book.style!.fontSize, 48);
    await unmount(tester);
  });

  testWidgets('orden correcto completa y, con trace, muestra Ahora cópiala', (
    tester,
  ) async {
    await pumpView(tester, traced);
    expect(hud.message, 'Escucha y ordena la frase');
    expect(speech.spoken, [kListenOrderSentence]);
    expect(find.text('toca en orden'), findsOneWidget);
    final words = traced.words;
    for (var i = 0; i < words.length; i++) {
      await tapWord(tester, words[i]);
      expect(placedTexts(tester), words.sublist(0, i + 1));
    }
    expect(find.text('toca en orden'), findsNothing);
    expect(mistakes, 0);
    expect(find.text('⭐'), findsWidgets);
    // Cada palabra se dijo al colocarla; la frase completa llega después.
    expect(speech.spoken, [kListenOrderSentence, ...traced.words]);
    expect(find.byType(TracePad), findsNothing);
    expect(hud.message, kWellDone);
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.byType(TracePad), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(hud.message, kCopyIt);
    expect(find.byType(TracePad), findsOneWidget);
    expect(tester.widget<TracePad>(find.byType(TracePad)).phrase, traced.sentence);
    // Ya no están las palabras mezcladas ni las casillas.
    expect(find.byType(OrderSentenceView), findsOneWidget);
    expect(slots(), findsNothing);
    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(done, 0);
    expect(speech.spoken.last, 'mi oso me ama');
    expect(speech.spoken, hasLength(traced.words.length + 2));
    // Listo sin dibujar anima a seguir, sin contar como error.
    await tester.tap(find.widgetWithText(OptionButton, '✔ Listo'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(done, 0);
    expect(mistakes, 0);
    expect(hud.message, kTryAgain);
    expect(speech.spoken.last, kTryAgain);
    // Con la frase calcada termina la actividad.
    await tracePhrase(tester);
    await tester.tap(find.widgetWithText(OptionButton, '✔ Listo'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(done, 1);
    await tester.pump(const Duration(milliseconds: 1500));
    await unmount(tester);
  });

  testWidgets('con trace, tras decir la frase se dice la instrucción Ahora cópiala', (
    tester,
  ) async {
    await pumpView(tester, traced);
    await placeAll(tester, traced.words);
    await tester.pump(const Duration(milliseconds: 2000));
    expect(speech.spoken, isNot(contains(kCopyIt)));
    await tester.pump(const Duration(milliseconds: 2500));
    expect(speech.spoken.last, kCopyIt);
    expect(
      speech.spoken.where((t) => t == kCopyIt),
      hasLength(1),
    );
    await unmount(tester);
  });

  testWidgets('sin trace continúa solo', (tester) async {
    await pumpView(tester, plain);
    await placeAll(tester, plain.words);
    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 3500));
    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 600));
    expect(done, 1);
    expect(find.byType(TracePad), findsNothing);
    expect(hud.message, kWellDone);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(done, 1);
    await unmount(tester);
  });

  testWidgets('palabra incorrecta cuenta fallo y la esperada late', (
    tester,
  ) async {
    await pumpView(tester, traced);
    // Todas las palabras de esta frase son distintas: 'ama' nunca es la
    // primera esperada ('mi'), sea cual sea el orden del mezclado.
    expect(traced.words.toSet(), hasLength(traced.words.length));
    await tester.tap(fresh('ama'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(mistakes, 1);
    expect(tester.widget<OptionButton>(fresh('ama')).state, OptionState.wrong);
    expect(tester.widget<OptionButton>(fresh('mi')).state, OptionState.hint);
    expect(placedTexts(tester), isEmpty);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<OptionButton>(fresh('ama')).state, OptionState.idle);
    expect(tester.widget<OptionButton>(fresh('mi')).state, OptionState.hint);
    // Acertar quita el latido.
    await tapWord(tester, 'mi');
    expect(placedTexts(tester), ['mi']);
    expect(chips(tester).where((c) => c.state == OptionState.hint), isEmpty);
    expect(mistakes, 1);
    await unmount(tester);
  });

  testWidgets('acierto: mensaje amable en el globo al completar', (
    tester,
  ) async {
    await pumpView(tester, traced);
    for (final w in traced.words) {
      await tapWord(tester, w);
    }
    expect(hud.message, kWellDone);
    await tester.pump(const Duration(seconds: 2));
    await unmount(tester);
  });

  testWidgets('al colocar bien una palabra se dice en voz alta', (
    tester,
  ) async {
    await pumpView(tester, traced);
    await tapWord(tester, traced.words.first);
    expect(speech.spoken, [kListenOrderSentence, traced.words.first]);
    await unmount(tester);
  });

  testWidgets('fallo: mensaje amable en el globo y en voz alta', (
    tester,
  ) async {
    await pumpView(tester, traced);
    await tester.tap(fresh('ama'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(hud.message, kTryAgain);
    expect(speech.spoken, contains(kTryAgain));
    await tester.pump(const Duration(milliseconds: 600));
    await unmount(tester);
  });

  testWidgets('palabras repetidas: sirve cualquier ficha igual a la esperada', (
    tester,
  ) async {
    const act = OrderSentenceActivity(sentence: 'mi mamá y mi papá', trace: false);
    await pumpView(tester, act);
    // Con dos 'mi', tocar cualquiera de ellas como primera palabra acierta.
    await tapWord(tester, 'mi');
    expect(placedTexts(tester), ['mi']);
    expect(mistakes, 0);
    // La otra 'mi' no es la esperada ahora (toca 'mamá'): cuenta fallo.
    await tester.tap(fresh('mi'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(mistakes, 1);
    expect(placedTexts(tester), ['mi']);
    await tester.pump(const Duration(milliseconds: 500));
    await placeAll(tester, ['mamá', 'y', 'mi', 'papá']);
    expect(placedTexts(tester), act.words);
    expect(mistakes, 1);
    await tester.pump(const Duration(milliseconds: 4500));
    expect(done, 1);
    await unmount(tester);
  });

  testWidgets('botones con colores optionColors[i % 5]', (tester) async {
    await pumpView(tester, traced);
    final buttons = chips(tester);
    expect(buttons, hasLength(4));
    for (var i = 0; i < buttons.length; i++) {
      expect(buttons[i].color, Tokens.optionColors[i % 5]);
      expect(buttons[i].fontSize, 24);
    }
    await unmount(tester);
  });

  testWidgets('salir antes de los 900 ms no deja temporizadores ni onDone', (
    tester,
  ) async {
    await pumpView(tester, traced);
    await placeAll(tester, traced.words);
    await tester.pump(const Duration(milliseconds: 300));
    await unmount(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(done, 0);
    expect(hud.message, kWellDone);
  });

  testWidgets('salir durante el trazado no deja temporizadores', (tester) async {
    await pumpView(tester, traced);
    await placeAll(tester, traced.words);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byType(TracePad), findsOneWidget);
    await unmount(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(done, 0);
  });

  testWidgets('sin animaciones no hay confeti y el trazado funciona', (
    tester,
  ) async {
    await pumpView(tester, traced, disableAnimations: true);
    await placeAll(tester, traced.words);
    expect(find.text('⭐'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byType(TracePad), findsOneWidget);
    await tracePhrase(tester);
    await tester.tap(find.widgetWithText(OptionButton, '✔ Listo'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(done, 1);
    expect(find.text('⭐'), findsNothing);
    await unmount(tester);
  });

  testWidgets('no se desborda con 4 palabras y con el trazado en 360x640', (
    tester,
  ) async {
    await pumpView(tester, traced, scroll: false);
    expect(tester.takeException(), isNull);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(screen, const Size(360, 640));
    void inside(Rect r, String why) {
      expect(r.left, greaterThanOrEqualTo(0), reason: why);
      expect(r.right, lessThanOrEqualTo(360), reason: why);
      expect(r.top, greaterThanOrEqualTo(0), reason: why);
      expect(r.bottom, lessThanOrEqualTo(640), reason: why);
    }

    void check() {
      for (final w in traced.words) {
        final r = tester.getRect(find.widgetWithText(OptionButton, w));
        inside(r, w);
        expect(r.height, greaterThanOrEqualTo(Tokens.minTouch), reason: w);
      }
      for (final e in minis().evaluate()) {
        inside(tester.getRect(find.byWidget(e.widget)), 'mini');
      }
      inside(tester.getRect(slots()), 'slots');
      inside(tester.getRect(find.byType(Column).first), 'columna');
    }

    check();
    await placeAll(tester, traced.words);
    expect(tester.takeException(), isNull);
    check();
    await tester.pump(const Duration(milliseconds: 1000));
    expect(tester.takeException(), isNull);
    expect(find.byType(TracePad), findsOneWidget);
    inside(tester.getRect(find.byKey(const Key('trace-canvas'))), 'lienzo');
    inside(tester.getRect(find.widgetWithText(OptionButton, '🧽')), '🧽');
    inside(tester.getRect(find.widgetWithText(OptionButton, '✔ Listo')), 'ok');
    inside(tester.getRect(find.byType(TracePad)), 'pad');
    await tester.pump(const Duration(milliseconds: 1500));
    await unmount(tester);
  });

  testWidgets('lector de pantalla: cada mini-dibujo es un botón con su '
      'palabra y al activarlo la dice', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpView(tester, plain);
    final shown = [
      for (final e in minis().evaluate()) (e.widget as WordImage).word,
    ];
    expect(shown, isNotEmpty);
    for (final w in shown) {
      // Sólo el mini (aún no hay fichas colocadas; las fichas de respuesta
      // también se llaman como la palabra, por eso se busca el botón con
      // el dibujo dentro).
      final node = find.descendant(
        of: find.byType(Wrap).first,
        matching: find.bySemanticsLabel(w),
      );
      expect(node, findsOneWidget, reason: 'mini $w');
      expect(
        tester.getSemantics(node),
        matchesSemantics(label: w, isButton: true, hasTapAction: true),
      );
      speech.spoken.clear();
      semanticTap(tester, node);
      await tester.pump(const Duration(milliseconds: 50));
      expect(speech.spoken, [w]);
    }
    await unmount(tester);
    handle.dispose();
  });

  testWidgets('lector de pantalla: una ficha usada no se anuncia como botón '
      'y la colocada en las casillas sí se lee', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpView(tester, plain);
    await tapWord(tester, 'mi');
    // 'mi' sólo aparece una vez en la frase: la ficha quedó usada.
    expect(fresh('mi'), findsNothing);
    final reads = find.bySemanticsLabel('mi');
    expect(reads, findsOneWidget, reason: 'se lee una sola vez');
    expect(
      find.descendant(of: slots(), matching: reads),
      findsOneWidget,
      reason: 'la que se lee es la de las casillas',
    );
    final data = tester.getSemantics(reads).getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    expect(data.flagsCollection.isButton, isFalse);
    await tester.pump(const Duration(milliseconds: 500));
    await unmount(tester);
    handle.dispose();
  });
}

/// Activa el nodo como lo haría un lector de pantalla (doble toque).
void semanticTap(WidgetTester tester, Finder f) {
  final node = tester.getSemantics(f);
  node.owner!.performAction(node.id, SemanticsAction.tap);
}
