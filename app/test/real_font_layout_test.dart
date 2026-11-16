// Medidas con la fuente REAL de la app (Nunito). Sin cargarla, `flutter test`
// usa Ahem (cada glifo un cuadrado) y no detecta textos que se parten o cortan.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/activity_views.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';

class FakeSpeech implements SpeechService {
  final List<String> spoken = [];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

Future<void> loadNunito() async {
  final loader = FontLoader(kAppFontFamily)
    ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
  await loader.load();
}

void main() {
  setUpAll(loadNunito);

  late Book book;

  Future<void> loadBook(WidgetTester tester) async {
    book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('nacho'),
    ))!;
  }

  ActivityContext ctxFor(Level level) => ActivityContext(
    book: book,
    level: level,
    speech: FakeSpeech(),
    hud: LessonHud(),
    onMistake: () {},
    onDone: () {},
  );

  /// Monta [child] a 360 x [height] con la escala de texto [scale] y el tema
  /// de la app (Nunito).
  Future<void> pumpSized(
    WidgetTester tester,
    Widget child, {
    required double scale,
    double height = 640,
  }) async {
    tester.view
      ..physicalSize = Size(360, height)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  for (final levelId in ['qu', 'pr']) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('Aprende $levelId x$scale: cada sílaba en 1 renglón y '
          'dentro de su ficha', (tester) async {
        await loadBook(tester);
        final level = book.niveles.firstWhere((l) => l.id == levelId);
        await pumpSized(tester, LearnView(ctx: ctxFor(level)), scale: scale);
        expect(tester.takeException(), isNull);
        for (final s in level.silabas) {
          final tile = find.byKey(Key('syl-$s'));
          expect(tile, findsOneWidget);
          final textFinder = find.descendant(
            of: tile,
            matching: find.text(s),
          );
          expect(textFinder, findsOneWidget);
          final para = tester.renderObject<RenderParagraph>(
            find.descendant(of: tile, matching: find.byType(RichText)),
          );
          // Renglones reales del texto (el tamaño del RenderParagraph lo
          // recorta la caja, así que se cuentan las cajas de glifos).
          final boxes = para.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: s.length),
          );
          final lines = boxes.map((b) => b.top.round()).toSet();
          expect(
            lines,
            hasLength(1),
            reason: '"$s" se parte en ${lines.length} renglones',
          );
          final textW =
              boxes.map((b) => b.right).reduce((a, b) => a > b ? a : b) -
              boxes.map((b) => b.left).reduce((a, b) => a < b ? a : b);
          final textH =
              boxes.map((b) => b.bottom).reduce((a, b) => a > b ? a : b) -
              boxes.map((b) => b.top).reduce((a, b) => a < b ? a : b);
          // Escala con que se pinta (la de FittedBox; 1 si no la hay).
          final paraRect = tester.getRect(
            find.descendant(of: tile, matching: find.byType(RichText)),
          );
          final k = paraRect.width / para.size.width;
          // Lo pintado cabe en el interior de la ficha:
          // 76 - 2 x (relleno 10 + borde 3) = 50 px.
          final inner = tester.getRect(tile).deflate(13);
          expect(
            textW * k,
            lessThanOrEqualTo(inner.width + 0.5),
            reason: '"$s" pinta ${(textW * k).toStringAsFixed(1)} px '
                'en ${inner.width} px',
          );
          expect(
            textH * k,
            lessThanOrEqualTo(inner.height + 0.5),
            reason: '"$s" mide ${(textH * k).toStringAsFixed(1)} px de alto',
          );
          expect(paraRect.left, greaterThanOrEqualTo(inner.left - 0.5));
          expect(paraRect.right, lessThanOrEqualTo(inner.right + 0.5));
          // Y sigue siendo grande: al menos 60 % del tamaño pedido.
          expect(textH * k, greaterThan(0.6 * 30));
        }
        await tester.pump(const Duration(seconds: 1));
        await unmount(tester);
      });
    }
  }
}
