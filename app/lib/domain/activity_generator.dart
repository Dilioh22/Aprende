import 'dart:math';

import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/memory_pairs.dart';
import 'package:silabilandia/domain/syllabifier.dart';
import 'package:silabilandia/domain/syllable_stats.dart';

/// Cómo suena una sílaba, para no ofrecer juntas dos que se oyen igual ("ce" y
/// "se", "ge" y "je", "va" y "ba").
String soundOf(String syllable) => syllable
    .replaceAll('ch', 'C')
    .replaceAll('h', '')
    .replaceAll('ll', 'y')
    .replaceAll('qu', 'k')
    .replaceAllMapped(RegExp('gu([ei])'), (m) => 'G${m[1]}')
    .replaceAllMapped(RegExp('g([ei])'), (m) => 'j${m[1]}')
    .replaceAllMapped(RegExp('c([ei])'), (m) => 's${m[1]}')
    .replaceAll('c', 'k')
    .replaceAll('z', 's')
    .replaceAll('v', 'b')
    .toLowerCase();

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

  /// Opciones de "Escucha y toca", contando la correcta.
  static const maxOptions = 4;

  /// Los niveles con dos sílabas (gue/gui, que/qui…) se completan hasta aquí.
  static const minOptions = 3;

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
      out.add(
        SyllableListenActivity(
          syllable: s,
          options: _optionsFor(s, level, allLevels),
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
      out.add(
        SyllableListenActivity(
          syllable: e.key,
          options: _optionsFor(e.key, e.value, allLevels),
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

  /// [syllable] y otras de su nivel. Si son pocas se añaden de niveles
  /// anteriores, que el niño ya conoce y que no suenen igual a ninguna.
  List<String> _optionsFor(String syllable, Level home, List<Level> all) {
    final options = [
      syllable,
      ..._shuffled(
        home.silabas.where((x) => x != syllable),
      ).take(maxOptions - 1),
    ];
    final earlier = {
      for (final l in all)
        if (l.orden < home.orden) ...l.silabas.where((s) => s.length > 1),
    };
    for (final s in _shuffled(earlier)) {
      if (options.length >= minOptions) break;
      final sound = soundOf(s);
      if (options.every((o) => soundOf(o) != sound)) options.add(s);
    }
    return _shuffled(options);
  }
}
