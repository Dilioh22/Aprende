import 'dart:math';

import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/memory_pairs.dart';
import 'package:silabilandia/domain/syllabifier.dart';
import 'package:silabilandia/domain/syllable_stats.dart';

/// Genera la secuencia de actividades de un nivel a partir de sus datos.
class ActivityGenerator {
  ActivityGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  static const maxSyllables = 4;

  /// Sílabas de otros niveles que se repasan en cada lección.
  static const maxReview = 2;

  /// Sílabas de "Repite y escúchate" en cada lección.
  static const maxRepeats = 2;
  static const maxImages = 3;
  static const maxBuild = 3;
  static const maxBuildLetters = 10;

  List<T> _shuffled<T>(Iterable<T> items) => items.toList()..shuffle(_random);

  /// [distractorPool]: palabras con imagen de todo el libro, usadas como
  /// opciones incorrectas en "imagen → palabra".
  ///
  /// [stats] son las respuestas del niño: las sílabas del nivel que le cuestan
  /// no se quedan fuera, y se añade el repaso de hasta [maxReview] de los
  /// demás niveles ([allLevels]).
  List<Activity> generate(
    Level level, {
    required List<String> distractorPool,
    List<Level> allLevels = const [],
    SyllableStats? stats,
  }) {
    bool hard(String s) => stats?.isHard(s) ?? false;
    final out = <Activity>[const LookActivity(), const LearnActivity()];

    final syllables = _shuffled(level.silabas);
    final chosen = _shuffled(
      [
        ...syllables.where(hard),
        ...syllables.where((s) => !hard(s)),
      ].take(maxSyllables),
    );
    for (final s in chosen) {
      final others = _shuffled(level.silabas.where((x) => x != s)).take(3);
      out.add(
        SyllableListenActivity(
          syllable: s,
          options: _shuffled([s, ...others]),
        ),
      );
    }

    // Se dicen en voz alta sílabas que se acaban de reconocer.
    for (final s in chosen.take(maxRepeats)) {
      out.add(RepeatActivity(syllable: s));
    }

    // Repaso: cada sílaba entre las de su propio nivel, con las que se
    // confunde.
    final homes = <String, Level>{};
    for (final l in allLevels) {
      for (final s in l.silabas) {
        if (hard(s) && !level.silabas.contains(s)) {
          homes.putIfAbsent(s, () => l);
        }
      }
    }
    for (final e in _shuffled(homes.entries).take(maxReview)) {
      final others = _shuffled(e.value.silabas.where((x) => x != e.key));
      out.add(
        SyllableListenActivity(
          syllable: e.key,
          options: _shuffled([e.key, ...others.take(3)]),
          review: true,
        ),
      );
    }

    for (final w in _shuffled(level.palabrasConImagen).take(maxImages)) {
      final distractors = _shuffled(
        distractorPool.toSet().where((x) => x != w),
      ).take(2);
      out.add(
        ImageToWordActivity(word: w, options: _shuffled([w, ...distractors])),
      );
    }

    final pairs = pickMemoryPairs(
      syllables: _shuffled(level.silabas),
      words: _shuffled(level.palabrasConImagen),
    );
    if (pairs.length >= minMemoryPairs) {
      out.add(
        MemoryActivity(
          cards: _shuffled([
            for (final p in pairs) ...[
              MemoryCard(pair: p, isImage: false),
              MemoryCard(pair: p, isImage: true),
            ],
          ]),
        ),
      );
    }

    final buildable = level.palabrasConImagen.where((w) {
      final s = syllabify(w);
      return s.length >= 2 && s.length <= 3 && w.length <= maxBuildLetters;
    });
    for (final w in _shuffled(buildable).take(maxBuild)) {
      out.add(BuildWordActivity(word: w, syllables: syllabify(w)));
    }

    final phrases = _shuffled(level.frases);
    for (var k = 0; k < phrases.length && k < 2; k++) {
      out.add(OrderSentenceActivity(sentence: phrases[k]));
    }

    final text = _shuffled(level.textosTrazo).firstOrNull;
    if (text != null) {
      // Mejor una frase que lleve lo que se acaba de trazar.
      final sentence =
          phrases.where((f) => f.contains(text)).firstOrNull ??
          phrases.firstOrNull;
      out.add(TraceActivity(text: text, sentence: sentence));
    }

    return out;
  }
}
