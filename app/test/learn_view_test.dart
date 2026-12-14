import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/book.dart';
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

void main() {
  late Book book;
  late FakeSpeech speech;
  late LessonHud hud;
  late Level level;
  late int done;
  late int mistakes;
  var last = (false, '');

  setUp(() {
    speech = FakeSpeech();
    hud = LessonHud();
    done = 0;
    mistakes = 0;
    last = (false, '');
  });

  Future<void> pumpLearn(WidgetTester tester, {String levelId = 'm'}) async {
    book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
    level = book.niveles.firstWhere((l) => l.id == levelId);
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctx = ActivityContext(
      book: book,
      level: level,
      speech: speech,
      hud: hud,
      onMistake: () => mistakes++,
      onDone: () => done++,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: LearnView(ctx: ctx)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  /// (esSilaba, texto) del elemento pedido ahora.
  (bool, String) target() {
    final m = hud.message;
    final isSyl = m.startsWith('Toca la sílaba: ');
    if (isSyl || m.startsWith('Toca la palabra: ')) {
      last = (isSyl, m.split(': ').last);
    }
    return last;
  }

  Finder itemFinder((bool, String) item) =>
      find.byKey(Key('${item.$1 ? 'syl' : 'word'}-${item.$2}'));

  Future<void> tapItem(WidgetTester tester, (bool, String) item) async {
    final f = itemFinder(item);
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> tapTarget(WidgetTester tester) async {
    final (s, t) = target();
    await tapItem(tester, (s, t));
  }

  /// Una sílaba que NO es la pedida ni una ya acertada ([done]); tocar una
  /// acertada solo repite la voz y no cuenta como fallo.
  (bool, String) wrongOne({Set<String> done = const {}}) {
    final (s, t) = target();
    final other = level.silabas.firstWhere(
      (x) => !(s && x == t) && !done.contains(x),
    );
    return (true, other);
  }

  Future<void> advance(WidgetTester tester) =>
      tester.pump(const Duration(milliseconds: 950));

  testWidgets('muestra el contador y pide el primer elemento', (tester) async {
    await pumpLearn(tester);
    final total = level.silabas.length +
        level.palabrasConImagen.take(12).length;
    expect(find.text('✔ 0 de $total'), findsOneWidget);
    expect(hud.message, startsWith('Toca la '));
    // Al empezar: primero la instrucción; el objetivo llega tras la espera.
    expect(speech.spoken, [kListenTapSyllable]);
    await tester.pump(kListenTapSyllableWait);
    expect(speech.spoken, [kListenTapSyllable, hud.message.split(': ').last]);
    expect(find.text('Practicar ▶'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('la instrucción de sílaba se dice una vez, luego el objetivo', (
    tester,
  ) async {
    await pumpLearn(tester);
    expect(hud.message, startsWith('Toca la sílaba: '));
    final first = hud.message.split(': ').last;
    expect(speech.spoken, [kListenTapSyllable]);
    await tester.pump(kListenTapSyllableWait - const Duration(seconds: 1));
    expect(speech.spoken, [kListenTapSyllable]);
    await tester.pump(const Duration(seconds: 1));
    expect(speech.spoken, [kListenTapSyllable, first]);
    // El altavoz del globo repite solo el objetivo.
    hud.onSpeak!();
    expect(speech.spoken, [kListenTapSyllable, first, first]);
    // Segundo turno de sílaba: solo el objetivo, sin instrucción.
    await tapTarget(tester);
    await advance(tester);
    expect(hud.message, startsWith('Toca la sílaba: '));
    final second = hud.message.split(': ').last;
    expect(speech.spoken.last, second);
    expect(speech.spoken.where((t) => t == kListenTapSyllable), hasLength(1));
    await tester.pump(const Duration(seconds: 10));
    await unmount(tester);
  });

  testWidgets('la instrucción de palabra se dice solo en la primera palabra', (
    tester,
  ) async {
    await pumpLearn(tester);
    for (var i = 0; i < level.silabas.length; i++) {
      await tapTarget(tester);
      await advance(tester);
      await tester.pump(const Duration(seconds: 1));
    }
    expect(hud.message, startsWith('Toca la palabra: '));
    final first = hud.message.split(': ').last;
    expect(speech.spoken.last, kTapWord);
    await tester.pump(kTapWordWait);
    expect(speech.spoken.last, first);
    // Segunda palabra: solo el objetivo.
    await tapTarget(tester);
    await advance(tester);
    expect(hud.message, startsWith('Toca la palabra: '));
    expect(speech.spoken.last, hud.message.split(': ').last);
    expect(speech.spoken.where((t) => t == kTapWord), hasLength(1));
    await tester.pump(const Duration(seconds: 10));
    await unmount(tester);
  });

  testWidgets('salir antes de la espera no dice el objetivo ni deja timers', (
    tester,
  ) async {
    await pumpLearn(tester);
    await unmount(tester);
    await tester.pump(kListenTapSyllableWait * 2);
    expect(speech.spoken, [kListenTapSyllable]);
  });

  testWidgets('salir antes de la espera de la primera palabra no la dice', (
    tester,
  ) async {
    await pumpLearn(tester);
    for (var i = 0; i < level.silabas.length; i++) {
      await tapTarget(tester);
      await advance(tester);
      await tester.pump(const Duration(seconds: 1));
    }
    expect(speech.spoken.last, kTapWord);
    final n = speech.spoken.length;
    await unmount(tester);
    await tester.pump(kTapWordWait * 2);
    expect(speech.spoken, hasLength(n));
  });

  testWidgets('una palabra pedida muestra su dibujo; una sílaba no', (
    tester,
  ) async {
    await pumpLearn(tester);
    var sawSyl = false;
    var sawWord = false;
    for (var i = 0; i < 40 && !(sawSyl && sawWord); i++) {
      final (s, _) = target();
      if (s) {
        sawSyl = true;
        expect(find.byType(WordImage), findsNothing);
      } else {
        sawWord = true;
        expect(find.byType(WordImage), findsOneWidget);
      }
      await tapTarget(tester);
      await advance(tester);
      await tester.pump(const Duration(seconds: 1));
    }
    expect(sawSyl && sawWord, isTrue);
    await unmount(tester);
  });

  testWidgets('la sílaba del nivel se resalta en rosa dentro de las palabras', (
    tester,
  ) async {
    await pumpLearn(tester);
    final rich = find.descendant(
      of: find.byKey(const Key('word-loma')),
      matching: find.byType(RichText),
    );
    expect(rich, findsOneWidget);
    final root = tester.widget<RichText>(rich).text;
    final pieces = <TextSpan>[];
    root.visitChildren((s) {
      if (s is TextSpan && s.text != null) pieces.add(s);
      return true;
    });
    final pink = pieces.where((s) => s.style?.color == Tokens.pink).toList();
    expect(pink.map((s) => s.text), contains('ma'));
    expect(pink.any((s) => s.text == 'lo'), isFalse);
    await unmount(tester);
  });

  testWidgets('acierto marca ✔ y avanza tras 900 ms', (tester) async {
    await pumpLearn(tester);
    final first = target();
    final msg1 = hud.message;
    await tapTarget(tester);
    expect(find.descendant(
      of: itemFinder(first),
      matching: find.text('✔'),
    ), findsOneWidget);
    expect(find.textContaining('✔ 0 de'), findsOneWidget);
    // El niño respondió antes de la espera: solo suena el acierto, no el objetivo repetido.
    expect(speech.spoken, [kListenTapSyllable, first.$2]);
    expect(hud.message, kWellDone);
    await tester.pump(const Duration(milliseconds: 700));
    expect(hud.message, kWellDone);
    await tester.pump(const Duration(milliseconds: 250));
    expect(hud.message, isNot(kWellDone));
    expect(hud.message, isNot(msg1));
    expect(mistakes, 0);
    await tester.pump(const Duration(seconds: 1));
    await unmount(tester);
  });

  testWidgets('acierto: mensaje amable en el globo', (tester) async {
    await pumpLearn(tester);
    await tapItem(tester, target());
    expect(hud.message, kWellDone);
    await tester.pump(const Duration(seconds: 2));
    await unmount(tester);
  });

  testWidgets('fallo marca ✖, dice la frase amable y cuenta un fallo', (tester) async {
    await pumpLearn(tester);
    final w = wrongOne();
    await tapItem(tester, w);
    expect(mistakes, 1);
    expect(speech.spoken, contains(kTryAgain));
    expect(speech.spoken, isNot(contains('no')));
    expect(find.descendant(
      of: itemFinder(w),
      matching: find.text('✖'),
    ), findsOneWidget);
    expect(hud.message, kTryAgain);
    expect(find.byKey(const Key('learn-hint')), findsNothing);
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.text('✖'), findsNothing);
    // El objetivo sigue siendo el mismo.
    expect(find.byKey(const Key('learn-hint')), findsNothing);
    await unmount(tester);
  });

  testWidgets('tras 2 fallos seguidos late la respuesta correcta', (
    tester,
  ) async {
    await pumpLearn(tester);
    final (s, t) = target();
    final w = wrongOne();
    await tapItem(tester, w);
    await tester.pump(const Duration(milliseconds: 750));
    await tapItem(tester, w);
    expect(mistakes, 2);
    expect(hud.message, kTryAgain);
    expect(
      find.descendant(
        of: itemFinder((s, t)),
        matching: find.byKey(const Key('learn-hint')),
      ),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 750));
    // Acertar quita la pista y reinicia el contador de fallos.
    await tapItem(tester, (s, t));
    await advance(tester);
    expect(find.byKey(const Key('learn-hint')), findsNothing);
    final w2 = wrongOne(done: {t});
    await tapItem(tester, w2);
    expect(hud.message, kTryAgain);
    expect(find.byKey(const Key('learn-hint')), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await unmount(tester);
  });

  testWidgets('tocar un hecho repite la voz sin contar fallo', (tester) async {
    await pumpLearn(tester);
    final (s, t) = target();
    await tapItem(tester, (s, t));
    await advance(tester);
    await tester.pump(const Duration(seconds: 1));
    final before = speech.spoken.where((x) => x == t).length;
    await tapItem(tester, (s, t));
    expect(speech.spoken.where((x) => x == t).length, before + 1);
    expect(mistakes, 0);
    expect(find.text('✖'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await unmount(tester);
  });

  Future<void> finishAll(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      if (hud.message.startsWith('¡Muy bien! Ya')) break;
      await tapTarget(tester);
      await advance(tester);
      await tester.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('Practicar está deshabilitado hasta terminar', (tester) async {
    await pumpLearn(tester);
    final opacity = tester.widget<Opacity>(
      find.byKey(const Key('practicar-opacity')),
    );
    expect(opacity.opacity, closeTo(0.35, 0.001));
    await tester.tap(find.text('Practicar ▶'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(done, 0);
    await unmount(tester);
  });

  testWidgets('se habilita al terminar y llama onDone', (tester) async {
    await pumpLearn(tester);
    await finishAll(tester);
    expect(hud.message, '¡Muy bien! Ya sabes todo');
    expect(speech.spoken, contains('Muy bien'));
    expect(find.byType(WordImage), findsNothing);
    final total = level.silabas.length +
        level.palabrasConImagen.take(12).length;
    expect(find.text('✔ $total de $total'), findsOneWidget);
    final opacity = tester.widget<Opacity>(
      find.byKey(const Key('practicar-opacity')),
    );
    expect(opacity.opacity, 1);
    await tester.ensureVisible(find.text('Practicar ▶'));
    await tester.tap(find.text('Practicar ▶'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(done, 1);
    expect(mistakes, 0);
    await unmount(tester);
  });

  testWidgets('salir a mitad no deja timers', (tester) async {
    await pumpLearn(tester);
    final w = wrongOne();
    await tapItem(tester, w);
    await tapTarget(tester);
    await unmount(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin overflow a 360x640 con movimiento reducido', (tester) async {
    book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
    level = book.niveles.firstWhere((l) => l.id == 'm');
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctx = ActivityContext(
      book: book,
      level: level,
      speech: speech,
      hud: hud,
      onMistake: () => mistakes++,
      onDone: () => done++,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: SingleChildScrollView(child: LearnView(ctx: ctx)),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final w = wrongOne();
    await tapItem(tester, w);
    await tapItem(tester, w);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
    await unmount(tester);
  });

  String? previewWord(WidgetTester tester) {
    final f = find.byType(WordImage);
    if (f.evaluate().isEmpty) return null;
    return tester.widget<WordImage>(f).word;
  }

  testWidgets('la vista previa no salta antes de que llegue el mensaje', (
    tester,
  ) async {
    await pumpLearn(tester);
    var checked = 0;
    for (var i = 0; i < 40 && checked < 4; i++) {
      final cur = target();
      final before = previewWord(tester);
      expect(before, cur.$1 ? isNull : cur.$2);
      final msg = hud.message;
      await tapTarget(tester);
      await tester.pump(const Duration(milliseconds: 350));
      expect(hud.message, kWellDone);
      expect(msg, startsWith('Toca la'));
      expect(previewWord(tester), before);
      expect(find.textContaining('✔ ${i + 1} de'), findsNothing);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('✔ ${i + 1} de'), findsOneWidget);
      if (hud.message.startsWith('Toca la')) {
        final nx = target();
        expect(previewWord(tester), nx.$1 ? isNull : nx.$2);
      }
      checked++;
      await tester.pump(const Duration(seconds: 1));
    }
    await unmount(tester);
  });

  testWidgets('Practicar espera al mensaje final tras el último acierto', (
    tester,
  ) async {
    await pumpLearn(tester);
    final total =
        level.silabas.length + level.palabrasConImagen.take(12).length;
    for (var i = 0; i < total - 1; i++) {
      await tapTarget(tester);
      await advance(tester);
      await tester.pump(const Duration(seconds: 1));
    }
    await tapTarget(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(hud.message, kWellDone);
    expect(
      tester
          .widget<Opacity>(find.byKey(const Key('practicar-opacity')))
          .opacity,
      closeTo(0.35, 0.001),
    );
    await tester.tap(find.text('Practicar ▶'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 10));
    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 550));
    expect(hud.message, '¡Muy bien! Ya sabes todo');
    expect(
      tester
          .widget<Opacity>(find.byKey(const Key('practicar-opacity')))
          .opacity,
      1,
    );
    await tester.pump(const Duration(seconds: 1));
    await unmount(tester);
  });
}
