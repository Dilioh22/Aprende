import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/domain/games/areas.dart';
import 'package:silabilandia/domain/games/emotion.dart';
import 'package:silabilandia/domain/games/game_activity.dart';
import 'package:silabilandia/domain/games/game_generator.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/games/letter_names.dart';
import 'package:silabilandia/features/create/paint_pictures.dart';
import 'package:silabilandia/features/create/scene_screen.dart';

void main() {
  /// Todos los ejercicios de cada nivel, con muchas semillas.
  Iterable<(GameLevel, GameActivity)> all() sync* {
    for (var seed = 0; seed < 60; seed++) {
      final g = GameGenerator(Random(seed));
      for (final l in gameLevels) {
        for (final a in g.generate(l)) {
          yield (l, a);
        }
      }
    }
  }

  test('los ids de los niveles no se repiten', () {
    expect(gameLevels.map((l) => l.id).toSet(), hasLength(gameLevels.length));
  });

  test('cada ejercicio tiene una sola respuesta clara', () {
    for (final (l, a) in all()) {
      switch (a) {
        case MemoryGame(:final cards):
          final pairs = (l.spec as MemorySpec).pairs;
          expect(cards, hasLength(pairs * 2));
          for (final p in {for (final c in cards) c.pair}) {
            expect(cards.where((c) => c.pair == p), hasLength(2));
          }
        case PuzzleGame(:final order, :final columns, :final rows):
          expect(order.toSet(), hasLength(columns * rows));
        case SeriesGame(:final shown, :final answer, :final options):
          expect(options.toSet(), hasLength(3));
          expect(options, contains(answer));
          expect(shown, contains(answer));
        case ShadowGame(:final item, :final options):
          expect(options.toSet(), hasLength((l.spec as ShadowSpec).count));
          expect(options, contains(item));
        case OddGame(:final items, :final odd):
          expect(items, hasLength(4));
          expect(items.where((i) => i == items[odd]), hasLength(1));
        case SortGame(:final items, :final bins):
          expect({for (final i in items) i.bin}, {0, 1});
          expect(bins, hasLength(2));
        case FirstLetterGame(:final word, :final options):
          expect(
            options.toSet(),
            hasLength((l.spec as FirstLetterSpec).options),
          );
          expect(options, contains(word.letter));
          for (final same in ['bv', 'csz']) {
            expect(
              options.where(same.contains).length,
              lessThan(2),
              reason: '$options suenan igual',
            );
          }
        case MeetEmotionGame():
          break;
        case PickEmotionGame(:final target, :final options):
          expect(options.toSet(), hasLength(options.length));
          expect(options, contains(target));
        case SituationGame(:final situation, :final options):
          expect(options.toSet(), hasLength(3));
          expect(options.where(situation.feels.contains), isNotEmpty);
          expect(
            options.where((e) => !situation.feels.contains(e)),
            isNotEmpty,
          );
      }
    }
  });

  test('existen todos los dibujos', () {
    final files = [
      for (final p in kPuzzlePictures) p.asset,
      for (final s in kSituations) s.asset,
      for (final a in EmotionActor.values)
        for (final e in Emotion.values) a.asset(e),
      for (final w in kLetterWords)
        w.item?.asset ?? 'assets/figuras/${w.figure}/reposo.webp',
      for (final k in kStickerWords.keys)
        if (k.startsWith('f:')) 'assets/figuras/${k.substring(2)}/reposo.webp',
    ];
    expect(files.where((f) => !File(f).existsSync()), isEmpty);
  });

  test('las letras de las palabras tienen nombre', () {
    expect(
      kLetterWords.where((w) => !kLetterNames.containsKey(w.letter)),
      isEmpty,
    );
  });

  test('las áreas guardadas se leen aunque falte alguna', () {
    expect(Area.parse('memoria,ya_no_existe,logica'), [
      Area.memoria,
      Area.logica,
    ]);
    expect(Area.parse(null), isEmpty);
    expect(Area.parse(''), isEmpty);
  });

  test('una obra dañada no impide ver las demás', () {
    final works = Work.parse(
      '[{"id":1,"tipo":"dibujo","trazos":[[-1,36,[10,20,30,40]]]},'
      '{"id":2,"tipo":"dibujo"},{"id":3,"tipo":"futuro"},7]',
    );
    expect(works.map((w) => w.id), [1]);
    expect(works.single.toJson()['trazos'], [
      [
        -1,
        36,
        [10, 20, 30, 40],
      ],
    ]);
    expect(Work.parse('no es json'), isEmpty);
  });

  test('cada parte para colorear se puede tocar', () {
    for (final p in kPaintPictures) {
      for (var i = 0; i < p.parts.length; i++) {
        final r = p.parts[i].path.getBounds();
        var reachable = false;
        for (var x = 0.0; x <= 1 && !reachable; x += .05) {
          for (var y = 0.0; y <= 1; y += .05) {
            final at = r.topLeft + Offset(r.width * x, r.height * y);
            if (p.partAt(at) == i) reachable = true;
          }
        }
        expect(reachable, isTrue, reason: '${p.name}: ${p.parts[i].name}');
      }
    }
  });
}
