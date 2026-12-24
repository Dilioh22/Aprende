// Las actividades con cada tipo de letra, con las fuentes reales.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/speech/voice_recorder.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/activity_generator.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/activity_views.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';

import 'fake_voice_recorder.dart';

class _FakeSpeech implements SpeechService {
  @override
  Future<void> speak(String text) async {}

  @override
  Future<void> stop() async {}
}

void main() {
  late Book book;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (family, files) in [
      (kAppFontFamily, ['Nunito-Regular', 'Nunito-Bold']),
      (kCursiveFontFamily, ['PlaywriteMX-Regular']),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
      }
      await loader.load();
    }
    book = await BookRepository().load('silabilandia');
  });

  test('mayúscula respeta tildes y ñ; las demás no cambian el texto', () {
    expect(LetterStyle.upper.show('piñón güe'), 'PIÑÓN GÜE');
    expect(LetterStyle.lower.show('mamá'), 'mamá');
    expect(LetterStyle.cursive.show('mamá'), 'mamá');
  });

  for (final letters in LetterStyle.values) {
    testWidgets('en ${letters.name} ninguna actividad se desborda a 360 dp', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(360, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final pool = {for (final l in book.niveles) ...l.palabrasConImagen};
      // Un nivel de cada seis: cubre los tres mundos.
      for (var i = 0; i < book.niveles.length; i += 6) {
        final level = book.niveles[i];
        final activities = ActivityGenerator().generate(
          level,
          distractorPool: pool.toList(),
        );
        for (final a in activities) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                voiceRecorderProvider.overrideWithValue(FakeVoiceRecorder()),
              ],
              child: MaterialApp(
                theme: buildTheme(),
                home: LetterStyleScope(
                  letterStyle: letters,
                  child: Scaffold(
                    body: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 37),
                      child: SingleChildScrollView(
                        child: buildActivityView(
                          a,
                          ActivityContext(
                            book: book,
                            level: level,
                            speech: _FakeSpeech(),
                            hud: LessonHud(),
                            onMistake: () {},
                            onDone: () {},
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull, reason: '${level.id}: $a');
          if (a is TraceActivity) {
            final canvas = tester.widget<CustomPaint>(
              find.byKey(const Key('trace-canvas')),
            );
            final painter = canvas.painter! as TracePainter;
            expect(painter.lines.join(' '), letters.show(a.text));
            expect(painter.guide, isNotNull, reason: a.text);
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 5));
        }
      }
    });

    // Con la letra más alta y más larga del libro, lo trazado queda dentro.
    test('en ${letters.name} el trazo cabe en el lienzo', () {
      for (final width in [222.0, 190.0]) {
        for (final text in {for (final l in book.niveles) ...l.textosTrazo}) {
          final layout = layoutTracePhrase(letters.show(text), width, letters);
          final targets = traceTargets(
            Size(width + 32, 210),
            layout.fontSize,
            layout.lines,
            letters,
          );
          expect(targets, isNotEmpty, reason: text);
          expect(layout.fontSize, greaterThanOrEqualTo(32), reason: text);
          for (final p in targets.expand((t) => t.strokes).expand((s) => s)) {
            expect(p.dx, inInclusiveRange(0, width + 32), reason: text);
            expect(p.dy, inInclusiveRange(0, 210), reason: text);
          }
        }
      }
    });
  }
}
