import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/scoring.dart';

void main() {
  group('starsForMistakes', () {
    const cases = <int, int>{
      0: 3,
      1: 3,
      2: 2,
      4: 2,
      5: 1,
      20: 1,
    };
    cases.forEach((mistakes, stars) {
      test('$mistakes fallos -> $stars estrellas', () {
        expect(starsForMistakes(mistakes), stars);
      });
    });

    test('fallos negativos se tratan como 0', () {
      expect(starsForMistakes(-3), 3);
    });
  });

  group('ScoreCalculator', () {
    test('acierto a la primera suma base + bonus', () {
      final s = ScoreCalculator()..answer(correctOnFirstTry: true);
      expect(
        s.points,
        ScoreCalculator.basePoints + ScoreCalculator.firstTryBonus,
      );
      expect(s.mistakes, 0);
    });

    test('acierto tras error suma solo base y cuenta el fallo', () {
      final s = ScoreCalculator()..answer(correctOnFirstTry: false);
      expect(s.points, ScoreCalculator.basePoints);
      expect(s.mistakes, 1);
    });

    test('resultado final combina puntos y estrellas', () {
      final s = ScoreCalculator()
        ..answer(correctOnFirstTry: true)
        ..answer(correctOnFirstTry: true)
        ..answer(correctOnFirstTry: false);
      final r = s.result();
      expect(r.mistakes, 1);
      expect(r.stars, 3);
      expect(r.points, 2 * 15 + 10);
    });

    test('muchos fallos dan 1 estrella', () {
      final s = ScoreCalculator();
      for (var i = 0; i < 6; i++) {
        s.answer(correctOnFirstTry: false);
      }
      expect(s.result().stars, 1);
    });
  });

  test('addMistakes suma fallos sin puntos', () {
    final c = ScoreCalculator()..addMistakes(3);
    expect(c.mistakes, 3);
    expect(c.points, 0);
  });
}
