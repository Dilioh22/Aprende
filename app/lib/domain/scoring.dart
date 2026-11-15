import 'dart:math';

import 'package:flutter/foundation.dart';

/// Estrellas (1-3) según los fallos del nivel. Regla del prototipo.
int starsForMistakes(int mistakes) {
  final m = max(0, mistakes);
  if (m <= 1) return 3;
  if (m <= 4) return 2;
  return 1;
}

@immutable
class LevelResult {
  const LevelResult({
    required this.stars,
    required this.points,
    required this.mistakes,
  });

  final int stars;
  final int points;
  final int mistakes;
}

/// Acumula puntos y fallos mientras se juega un nivel.
class ScoreCalculator {
  static const basePoints = 10;
  static const firstTryBonus = 5;

  int _points = 0;
  int _mistakes = 0;

  int get points => _points;
  int get mistakes => _mistakes;

  /// Registra una actividad resuelta. Si no fue a la primera, [mistakes]
  /// indica cuántos fallos hubo (mínimo 1).
  void answer({required bool correctOnFirstTry, int? mistakes}) {
    _points += basePoints;
    if (correctOnFirstTry) {
      _points += firstTryBonus;
    } else {
      _mistakes += max(1, mistakes ?? 1);
    }
  }

  /// Suma fallos sin otorgar puntos.
  void addMistakes(int count) => _mistakes += max(0, count);

  LevelResult result() => LevelResult(
    stars: starsForMistakes(_mistakes),
    points: _points,
    mistakes: _mistakes,
  );
}
