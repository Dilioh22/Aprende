import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/syllabifier.dart';

/// Con menos parejas no hay juego: el nivel sigue sin memoria.
const minMemoryPairs = 2;
const maxMemoryPairs = 3;

const _plain = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};

/// La tilde no cambia la sílaba que se busca: "má" también es "ma".
String _norm(String s) =>
    s.toLowerCase().replaceAllMapped(RegExp('[áéíóú]'), (m) => _plain[m[0]]!);

List<String> _syllablesOf(String word) => syllabify(word).map(_norm).toList();

/// Qué tan clara es la pareja: 0 si la palabra empieza con la sílaba, 1 si la
/// lleva completa más adelante, 2 si está al inicio o al final de otra sílaba
/// ("an" en ban-co), 3 si sus letras se ven seguidas entre dos sílabas ("ay" en
/// pla-ya, "uz" en bu-zo: así las enseñan esos niveles) y null si no la lleva.
int? _rank(String syllable, String word) {
  final target = _norm(syllable);
  final parts = _syllablesOf(word);
  if (parts.first == target) return 0;
  // Las vocales están en casi todas las palabras: solo vale la inicial.
  if (target.length == 1) return null;
  if (parts.contains(target)) return 1;
  final partial = parts.any((p) => p.startsWith(target) || p.endsWith(target));
  if (partial) return 2;
  // La c de "ch" no cuenta: "flecha" no lleva "ec".
  return _norm(word).contains(RegExp('$target(?!h)')) ? 3 : null;
}

/// Si el niño podría juntar [word] con [syllable] con razón.
bool _couldMatch(String syllable, String word) {
  final target = _norm(syllable);
  return target.length == 1
      ? _syllablesOf(word).contains(target)
      : _norm(word).contains(target);
}

/// Elige hasta [max] parejas sin ambigüedad: ningún dibujo del tablero lleva
/// la sílaba de otra pareja. Respeta el orden recibido entre las igual de
/// claras, así que quien llama decide el azar barajando las listas.
List<MemoryPair> pickMemoryPairs({
  required List<String> syllables,
  required List<String> words,
  int max = maxMemoryPairs,
}) {
  final candidates = <List<MemoryPair>>[
    for (final s in syllables)
      [
        for (var rank = 0; rank <= 3; rank++)
          for (final w in words)
            if (_rank(s, w) == rank) MemoryPair(syllable: s, word: w),
      ],
  ];

  bool compatible(MemoryPair a, MemoryPair b) =>
      a.word != b.word &&
      !_couldMatch(a.syllable, b.word) &&
      !_couldMatch(b.syllable, a.word);

  var best = <MemoryPair>[];
  void search(int index, List<MemoryPair> chosen) {
    if (chosen.length > best.length) best = chosen;
    if (best.length >= max || index >= candidates.length) return;
    for (final c in candidates[index]) {
      if (chosen.every((p) => compatible(p, c))) {
        search(index + 1, [...chosen, c]);
        if (best.length >= max) return;
      }
    }
    search(index + 1, chosen);
  }

  search(0, const []);
  return best;
}
