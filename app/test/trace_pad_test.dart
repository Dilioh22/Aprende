import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';

import 'trace_helper.dart';

void main() {
  late int done;
  late int retries;
  late int letters;

  setUp(() => done = retries = letters = 0);

  Future<void> pumpPad(
    WidgetTester tester, {
    String phrase = 'mi oso me ama',
    bool scroll = false,
    bool disableAnimations = false,
    bool accessibleNavigation = false,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pad = TracePad(
      phrase: phrase,
      onDone: () => done++,
      onRetry: () => retries++,
      onLetter: () => letters++,
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(
            disableAnimations: disableAnimations,
            accessibleNavigation: accessibleNavigation,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: scroll
              ? SingleChildScrollView(
                  // Relleno para que de verdad haya algo que desplazar.
                  child: Column(children: [pad, const SizedBox(height: 900)]),
                )
              : pad,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  Finder canvas() => find.byKey(const Key('trace-canvas'));
  TracePainter painter(WidgetTester tester) =>
      tester.widget<CustomPaint>(canvas()).painter! as TracePainter;
  Finder button(String label) => find.widgetWithText(OptionButton, label);

  Future<void> scribble(WidgetTester tester) async {
    final start = tester.getCenter(canvas());
    final g = await tester.startGesture(start);
    for (var k = 1; k <= 5; k++) {
      await g.moveBy(const Offset(10, 4));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump();
  }

  testWidgets('dibujar con el dedo deja trazos (CustomPaint repinta)', (
    tester,
  ) async {
    await pumpPad(tester);
    expect(painter(tester).strokes, isEmpty);
    await scribble(tester);
    final strokes = painter(tester).strokes;
    expect(strokes, hasLength(1));
    expect(strokes.first.length, greaterThan(2));
    await scribble(tester);
    expect(painter(tester).strokes, hasLength(2));
    expect(painter(tester).phrase, 'mi oso me ama');
    await unmount(tester);
  });

  testWidgets('un toque suelto deja un punto', (tester) async {
    await pumpPad(tester);
    await tester.tapAt(tester.getCenter(canvas()));
    await tester.pump();
    final strokes = painter(tester).strokes;
    expect(strokes, hasLength(1));
    expect(strokes.first, hasLength(1));
    await unmount(tester);
  });

  testWidgets('🧽 borra los trazos', (tester) async {
    await pumpPad(tester);
    await scribble(tester);
    await tester.tapAt(tester.getCenter(canvas()) + const Offset(30, 30));
    await tester.pump();
    expect(painter(tester).strokes, hasLength(2));
    await tester.tap(button('🧽'));
    await tester.pump();
    expect(painter(tester).strokes, isEmpty);
    expect(painter(tester).lines, isNotEmpty);
    expect(done, 0);
    // Se puede volver a dibujar.
    await scribble(tester);
    expect(painter(tester).strokes, hasLength(1));
    await unmount(tester);
  });

  Future<void> tapListo(WidgetTester tester) async {
    await tester.tap(button('✔ Listo'));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('✔ Listo con la frase calcada termina y celebra', (tester) async {
    await pumpPad(tester);
    await tracePhrase(tester);
    await tapListo(tester);
    expect(done, 1);
    expect(retries, 0);
    expect(find.text('⭐'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 1500));
    await unmount(tester);
  });

  testWidgets('✔ Listo sin dibujar no termina, por más que se pulse', (
    tester,
  ) async {
    await pumpPad(tester);
    for (var i = 1; i <= kMaxTraceRetries + 2; i++) {
      await tapListo(tester);
      expect(retries, i);
    }
    expect(done, 0);
    await unmount(tester);
  });

  testWidgets('a medias: marca las letras que faltan, conserva lo dibujado y '
      'al completarlas termina', (tester) async {
    await pumpPad(tester);
    await tracePhrase(tester, to: 5);
    final drawn = painter(tester).strokes.length;
    await tapListo(tester);
    expect(done, 0);
    expect(retries, 1);
    expect(painter(tester).missing, hasLength(5));
    expect(painter(tester).strokes, hasLength(drawn));
    await tracePhrase(tester, from: 5);
    await tapListo(tester);
    expect(done, 1);
    await tester.pump(const Duration(milliseconds: 1500));
    await unmount(tester);
  });

  testWidgets('un garabato se borra; al tercer intento se deja seguir', (
    tester,
  ) async {
    await pumpPad(tester);
    Future<void> mess() async {
      final box = tester.getRect(canvas());
      final g = await tester.startGesture(box.topLeft + const Offset(5, 5));
      for (var k = 1; k <= 30; k++) {
        await g.moveTo(
          box.topLeft + Offset(k * 10, k.isEven ? 5 : box.height - 5),
        );
      }
      await g.up();
      await tester.pump();
    }

    for (var i = 1; i < kMaxTraceRetries; i++) {
      await mess();
      await tapListo(tester);
      expect(done, 0);
      expect(retries, i);
      expect(painter(tester).strokes, isEmpty);
    }
    await mess();
    await tapListo(tester);
    expect(done, 1);
    await tester.pump(const Duration(milliseconds: 1500));
    await unmount(tester);
  });

  testWidgets('con lector de pantalla no se exige el trazo', (tester) async {
    await pumpPad(tester, accessibleNavigation: true);
    await tapListo(tester);
    expect(done, 1);
    await tester.pump(const Duration(milliseconds: 1500));
    await unmount(tester);
  });

  testWidgets('sin animaciones: Listo no lanza confeti y dibujar funciona', (
    tester,
  ) async {
    await pumpPad(tester, disableAnimations: true);
    await tracePhrase(tester);
    expect(painter(tester).strokes, isNotEmpty);
    await tester.tap(button('✔ Listo'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(done, 1);
    expect(find.text('⭐'), findsNothing);
    await unmount(tester);
  });

  testWidgets('el trazo usa Nunito y mide con el mismo estilo con que pinta', (
    tester,
  ) async {
    await pumpPad(tester);
    final p = painter(tester);
    expect(p.style.fontFamily, kAppFontFamily);
    expect(p.style.fontSize, p.fontSize);
    expect(p.style, traceTextStyle(p.fontSize));
    final layout = layoutTracePhrase('mi oso me ama', 328);
    expect(layout.style, traceTextStyle(layout.fontSize));
    expect(layout.style.fontFamily, kAppFontFamily);
    await unmount(tester);
  });

  test('layoutTracePhrase: la letra más grande que quepa', () {
    final syllable = layoutTracePhrase('ma', 328);
    expect(syllable.fontSize, 150);
    final word = layoutTracePhrase('bombero', 328);
    expect(word.fontSize, inExclusiveRange(32, 150));
    expect(word.lines, ['bombero']);

    const long = 'mi oso me ama mucho y mi papá también me ama';
    final phrase = layoutTracePhrase(long, 328);
    expect(phrase.fontSize, 32);
    expect(phrase.lines.join(' '), long);
  });

  testWidgets('la guía marca el primer trazo y avanza al dibujarlo', (
    tester,
  ) async {
    await pumpPad(tester, phrase: 'ma');
    final box = tester.getRect(canvas());
    final targets = traceTargets(
      box.size,
      painter(tester).fontSize,
      painter(tester).lines,
    );
    for (final t in targets) {
      for (final g in t.guide) {
        expect(painter(tester).guide, g);
        await drawStroke(tester, g);
      }
    }
    expect(painter(tester).guide, isNull);
    expect(letters, 2);
    await tester.tap(button('🧽'));
    await tester.pump();
    expect(painter(tester).guide, targets.first.guide.first);
    await unmount(tester);
  });

  testWidgets('un resbalón se borra y lo bien hecho se conserva', (
    tester,
  ) async {
    await pumpPad(tester, phrase: 'ma');
    await tracePhrase(tester, to: 1);
    final good = painter(tester).strokes.length;
    await drawStroke(tester, const [Offset(4, 205), Offset(324, 180)]);
    await tester.tap(button('✔ Listo'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(done, 0);
    expect(painter(tester).strokes, hasLength(good));
    expect(painter(tester).missing.single.index, 1);
    await tracePhrase(tester, from: 1);
    await tester.tap(button('✔ Listo'));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(done, 1);
    await unmount(tester);
  });

  testWidgets('arrastrar sobre el lienzo dentro de un scroll dibuja y no '
      'desplaza', (tester) async {
    await pumpPad(tester, scroll: true);
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scrollable.position.maxScrollExtent, greaterThan(100));
    final start = tester.getCenter(canvas());
    final g = await tester.startGesture(start);
    for (var k = 1; k <= 6; k++) {
      await g.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump();
    expect(painter(tester).strokes, hasLength(1));
    expect(painter(tester).strokes.first.length, greaterThan(3));
    expect(scrollable.position.pixels, 0);
    await unmount(tester);
  });

  testWidgets('el lienzo mide 210 de alto y los botones caben en 360x640', (
    tester,
  ) async {
    await pumpPad(tester);
    expect(tester.takeException(), isNull);
    final c = tester.getRect(canvas());
    expect(c.height, 210);
    expect(c.left, greaterThanOrEqualTo(0));
    expect(c.right, lessThanOrEqualTo(360));
    for (final l in ['🧽', '✔ Listo']) {
      final r = tester.getRect(button(l));
      expect(r.left, greaterThanOrEqualTo(0), reason: l);
      expect(r.right, lessThanOrEqualTo(360), reason: l);
      expect(r.bottom, lessThanOrEqualTo(640), reason: l);
      expect(r.height, greaterThanOrEqualTo(Tokens.minTouch), reason: l);
      expect(r.width, greaterThanOrEqualTo(Tokens.minTouch), reason: l);
    }
    expect(find.text('Repasa con el dedo ✏️'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('dibujar no vuelve a medir la frase (diseño en caché)', (
    tester,
  ) async {
    await pumpPad(tester);
    final before = painter(tester).lines;
    await scribble(tester);
    expect(painter(tester).strokes, hasLength(1));
    expect(identical(painter(tester).lines, before), isTrue);
    await unmount(tester);
  });

  testWidgets('lector de pantalla: "Borrar" y el lienzo con la frase', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpPad(tester);
    expect(find.bySemanticsLabel('Borrar'), findsOneWidget);
    expect(find.bySemanticsLabel('🧽'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Borrar')),
      matchesSemantics(label: 'Borrar', isButton: true, hasTapAction: true),
    );
    expect(
      find.bySemanticsLabel(
        RegExp('^Lienzo para repasar con el dedo: mi oso me ama'),
      ),
      findsOneWidget,
    );
    // Los botones siguen accesibles por separado.
    expect(find.bySemanticsLabel('✔ Listo'), findsOneWidget);
    // Borrar por el lector borra los trazos.
    await scribble(tester);
    expect(painter(tester).strokes, hasLength(1));
    semanticTap(tester, find.bySemanticsLabel('Borrar'));
    await tester.pump();
    expect(painter(tester).strokes, isEmpty);
    await unmount(tester);
    handle.dispose();
  });
}

/// Activa el nodo como lo haría un lector de pantalla (doble toque).
void semanticTap(WidgetTester tester, Finder f) {
  final node = tester.getSemantics(f);
  node.owner!.performAction(node.id, SemanticsAction.tap);
}
