import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/activity_generator.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/lesson_session.dart';
import 'package:silabilandia/domain/syllable_stats.dart';

Level _level(String id, int orden, List<String> silabas) => Level(
  orden: orden,
  id: id,
  mundo: 1,
  etiqueta: id,
  silabas: silabas,
  palabras: const [],
  palabrasConImagen: const [],
  frases: const [],
  color: 0xFF000000,
);

void main() {
  final m = _level('m', 1, ['ma', 'me', 'mi', 'mo', 'mu']);
  final p = _level('p', 2, ['pa', 'pe', 'pi', 'po', 'pu']);
  const wrong = [false, false];

  test('masteryOf: sin datos, en práctica, cuesta y domina', () {
    expect(masteryOf([]), SyllableMastery.unseen);
    expect(masteryOf([true, true]), SyllableMastery.practicing);
    expect(masteryOf([false]), SyllableMastery.practicing);
    expect(masteryOf([false, true, false]), SyllableMastery.hard);
    expect(masteryOf([true, true, true]), SyllableMastery.mastered);
  });

  test('una sílaba que costaba pasa a dominada con tres aciertos seguidos', () {
    expect(
      masteryOf([false, false, true, true, true]),
      SyllableMastery.mastered,
    );
    // Y los fallos antiguos se olvidan.
    expect(
      masteryOf([false, false, false, true, true, false, true, true]),
      SyllableMastery.practicing,
    );
  });

  test('no distingue tildes ni mayúsculas, pero sí la ñ', () {
    final s = SyllableStats()
      ..add('má', correct: false)
      ..add('MA', correct: false)
      ..add('ña', correct: true);
    expect(s.isHard('ma'), isTrue);
    expect(s.recent('na'), isEmpty);
  });

  List<SyllableListenActivity> listens(SyllableStats stats, int seed) =>
      ActivityGenerator(random: Random(seed))
          .generate(
            p,
            distractorPool: const [],
            allLevels: [m, p],
            stats: stats,
          )
          .whereType<SyllableListenActivity>()
          .toList();

  test('la lección repasa hasta dos sílabas difíciles de otros niveles', () {
    final stats = SyllableStats({'ma': wrong, 'me': wrong, 'mi': wrong});
    for (var seed = 0; seed < 20; seed++) {
      final review = listens(stats, seed).where((a) => a.review).toList();
      expect(review, hasLength(2));
      for (final a in review) {
        expect(stats.isHard(a.syllable), isTrue);
        expect(a.options, contains(a.syllable));
        expect(m.silabas, containsAll(a.options));
      }
    }
    expect(listens(SyllableStats(), 1).where((a) => a.review), isEmpty);
  });

  test('las difíciles del propio nivel siempre salen', () {
    final stats = SyllableStats({'pu': wrong});
    for (var seed = 0; seed < 20; seed++) {
      final own = listens(stats, seed);
      expect(own, hasLength(ActivityGenerator.maxSyllables));
      expect(own.map((a) => a.syllable), contains('pu'));
      expect(own.where((a) => a.review), isEmpty);
    }
  });

  test('fallar un repaso no resta estrellas ni suma puntos', () {
    final s = LessonSession(const [
      SyllableListenActivity(syllable: 'ma', options: ['ma'], review: true),
    ]);
    for (var i = 0; i < 6; i++) {
      s.mistake();
    }
    s.complete();
    expect(s.isFinished, isTrue);
    expect(s.result().stars, 3);
    expect(s.result().points, 0);
  });
}
