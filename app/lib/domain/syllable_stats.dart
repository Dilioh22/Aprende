import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/highlight.dart';

/// Respuestas recientes que se miran de cada sílaba.
const kRecentAnswers = 5;

/// Aciertos seguidos (los últimos) para dar una sílaba por dominada.
const kMasteredStreak = 3;

/// Fallos entre las respuestas recientes para decir que cuesta.
const kHardMistakes = 2;

/// Cómo va el niño con una sílaba.
enum SyllableMastery { unseen, practicing, hard, mastered }

/// Evalúa una sílaba por sus respuestas, de la más antigua a la más nueva
/// (`true` = acertó a la primera). Solo cuentan las [kRecentAnswers] últimas:
/// lo que costó hace tiempo se olvida al practicarlo.
SyllableMastery masteryOf(List<bool> answers) {
  if (answers.isEmpty) return SyllableMastery.unseen;
  final recent = _last(answers, kRecentAnswers);
  if (recent.length >= kMasteredStreak &&
      _last(recent, kMasteredStreak).every((ok) => ok)) {
    return SyllableMastery.mastered;
  }
  return recent.where((ok) => !ok).length >= kHardMistakes
      ? SyllableMastery.hard
      : SyllableMastery.practicing;
}

List<T> _last<T>(List<T> items, int n) =>
    items.length <= n ? items : items.sublist(items.length - n);

/// Respuestas recientes de un niño por sílaba. Las sílabas se comparan sin
/// tildes ni mayúsculas: "má" y "ma" son la misma.
class SyllableStats {
  SyllableStats([Map<String, List<bool>> answers = const {}]) {
    answers.forEach((s, list) {
      for (final ok in list) {
        add(s, correct: ok);
      }
    });
  }

  final Map<String, List<bool>> _answers = {};

  /// Añade la respuesta más nueva de [syllable].
  void add(String syllable, {required bool correct}) {
    final list = _answers.putIfAbsent(foldSyllable(syllable), () => [])
      ..add(correct);
    if (list.length > kRecentAnswers) list.removeAt(0);
  }

  /// Respuestas recientes de [syllable], de la más antigua a la más nueva.
  List<bool> recent(String syllable) =>
      List.unmodifiable(_answers[foldSyllable(syllable)] ?? const []);

  SyllableMastery of(String syllable) => masteryOf(recent(syllable));

  bool isHard(String syllable) => of(syllable) == SyllableMastery.hard;
}

/// Sílabas del libro por cómo va el niño con ellas, en el orden del libro y
/// sin repetir.
Map<SyllableMastery, List<String>> groupSyllables(
  Book book,
  SyllableStats stats,
) {
  final out = {for (final m in SyllableMastery.values) m: <String>[]};
  final levels = [...book.niveles]..sort((a, b) => a.orden.compareTo(b.orden));
  for (final s in {for (final l in levels) ...l.silabas}) {
    out[stats.of(s)]!.add(s);
  }
  return out;
}
