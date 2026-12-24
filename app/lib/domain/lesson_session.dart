import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/scoring.dart';

/// Estado de una lección en curso: actividad actual, fallos y puntaje.
///
/// "Mira" y "Aprende" son de enseñanza: no suman puntos, pero sus fallos
/// cuentan para las estrellas. "Repite" tampoco suma: nadie la corrige.
class LessonSession {
  LessonSession(this.activities);

  final List<Activity> activities;
  final ScoreCalculator _score = ScoreCalculator();

  int _index = 0;
  int _itemMistakes = 0;

  int get index => _index;
  bool get isFinished => _index >= activities.length;
  Activity? get current => isFinished ? null : activities[_index];

  /// Avance de 0 a 1.
  double get progress => activities.isEmpty ? 1 : _index / activities.length;

  /// Registra un fallo en la actividad actual.
  void mistake() {
    if (!isFinished) _itemMistakes++;
  }

  /// Da por resuelta la actividad actual y avanza a la siguiente.
  ///
  /// Con [practice] (ejercicio de práctica del tutorial) no suma puntos ni
  /// cuenta fallos. Tampoco el repaso de sílabas de otros niveles.
  void complete({bool practice = false}) {
    final a = current;
    if (a == null) return;
    final unscored =
        practice || (a is SyllableListenActivity && a.review);
    final teaching =
        a is LookActivity || a is LearnActivity || a is RepeatActivity;
    if (teaching) {
      if (!unscored) _score.addMistakes(_itemMistakes);
    } else if (!unscored) {
      _score.answer(
        correctOnFirstTry: _itemMistakes == 0,
        mistakes: _itemMistakes,
      );
    }
    _itemMistakes = 0;
    _index++;
  }

  LevelResult result() => _score.result();
}
