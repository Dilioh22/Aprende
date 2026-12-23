// Medidas con la fuente REAL de la app (Nunito). Sin cargarla, `flutter test`
// usa Ahem (cada glifo un cuadrado) y no detecta textos que se parten o cortan.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/activity_views.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';
import 'package:silabilandia/features/map/map_screen.dart';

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
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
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
    // Margen de la tarjeta crema de la lección (16) + borde (5) + relleno
    // (16): el ancho real que recibe la actividad.
    double inset = 0,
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
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: SingleChildScrollView(child: child),
          ),
        ),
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

  /// La palabra con dibujo más ancha del libro (Nunito Bold 48).
  String widestWord() {
    var best = '';
    var bestW = 0.0;
    for (final l in book.niveles) {
      for (final w in l.palabrasConImagen) {
        final tp = TextPainter(
          text: TextSpan(
            text: w,
            style: const TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: 48,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        if (tp.width > bestW) {
          bestW = tp.width;
          best = w;
        }
        tp.dispose();
      }
    }
    return best;
  }

  // Lienzo del trazo a 360 dp y a 320 dp, menos los márgenes internos.
  for (final maxWidth in [222.0, 190.0]) {
    testWidgets('Trazo a $maxWidth px: cada texto del libro cabe a lo ancho '
        'y a lo alto', (tester) async {
      await loadBook(tester);
      final phrases = {for (final l in book.niveles) ...l.textosTrazo};
      expect(phrases, isNotEmpty);
      final problems = <String>[];
      for (final phrase in phrases) {
        final layout = layoutTracePhrase(phrase, maxWidth);
        for (final line in layout.lines) {
          final tp = TextPainter(
            text: TextSpan(text: line, style: layout.style),
            textDirection: TextDirection.ltr,
          )..layout();
          final w = tp.width;
          tp.dispose();
          if (w > maxWidth + 0.5) {
            problems.add(
              '"$phrase": "$line" mide ${w.toStringAsFixed(1)} px '
              'a ${layout.fontSize}',
            );
          }
        }
        // Nada tan pequeño como la frase completa de antes.
        if (layout.fontSize < 46) {
          problems.add('"$phrase": letra de ${layout.fontSize}');
        }
        final h = layout.lines.length * layout.fontSize * 1.25;
        if (h > 210) {
          problems.add('"$phrase": ${layout.lines.length} renglones, alto $h');
        }
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }

  for (final scale in [1.0, 1.3, 1.6]) {
    testWidgets('Mira x$scale: la palabra más ancha cabe en un renglón', (
      tester,
    ) async {
      await loadBook(tester);
      final word = widestWord();
      final base = book.niveles.firstWhere((l) => l.id == 'm');
      final level = Level(
        orden: base.orden,
        id: base.id,
        mundo: base.mundo,
        etiqueta: base.etiqueta,
        silabas: base.silabas,
        palabras: base.palabras,
        palabrasConImagen: [word],
        frases: base.frases,
        color: base.color,
      );
      await pumpSized(
        tester,
        LookView(ctx: ctxFor(level)),
        scale: scale,
        inset: 37,
      );
      expect(tester.takeException(), isNull);
      final textFinder = find.text(word);
      expect(textFinder, findsOneWidget, reason: 'palabra $word');
      final para = tester.renderObject<RenderParagraph>(textFinder);
      final boxes = para.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: word.length),
      );
      final lines = boxes.map((b) => b.top.round()).toSet();
      expect(
        lines,
        hasLength(1),
        reason: '"$word" se parte en ${lines.length} renglones',
      );
      final textW =
          boxes.map((b) => b.right).reduce((a, b) => a > b ? a : b) -
          boxes.map((b) => b.left).reduce((a, b) => a < b ? a : b);
      final paraRect = tester.getRect(textFinder);
      final k = paraRect.width / para.size.width;
      // La píldora: relleno 22 + borde 4 por lado.
      final pill = tester.getRect(
        find
            .ancestor(of: textFinder, matching: find.byType(Container))
            .first,
      );
      expect(
        textW * k,
        lessThanOrEqualTo(pill.width - 2 * 26 + 0.5),
        reason: '"$word" pinta ${(textW * k).toStringAsFixed(1)} px',
      );
      await tester.pump(const Duration(seconds: 1));
      await unmount(tester);
    });
  }

  // Pantallas completas con la escala de texto muy grande (más que el tope de
  // 1.4 de la app) en un teléfono chico: no deben desbordarse.
  for (final scale in [1.5, 2.0]) {
    for (final pantalla in ['lección', 'mapa']) {
      testWidgets('Pantalla de $pantalla x$scale sin desbordes (360x640)', (
        tester,
      ) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await db
            .into(db.players)
            .insert(PlayersCompanion.insert(name: 'Jugador', avatar: 'lalo'));
        tester.view
          ..physicalSize = const Size(360, 640)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              speechServiceProvider.overrideWithValue(FakeSpeech()),
              bookRepositoryProvider.overrideWithValue(
                BookRepository(bundle: PlatformAssetBundle()),
              ),
            ],
            child: MaterialApp(
              theme: buildTheme(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: pantalla == 'lección'
                  ? const LessonScreen(levelId: 'qu')
                  : const MapScreen(),
            ),
          ),
        );
        for (var i = 0; i < 40; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pump(const Duration(milliseconds: 500));
        // Que de verdad se haya montado la pantalla (no un spinner).
        expect(
          pantalla == 'lección'
              ? find.byKey(const Key('lesson-bubble'))
              : find.text('Mundo 1: letras y sílabas'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await unmount(tester);
      });
    }
  }
}
