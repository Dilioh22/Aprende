import 'package:flutter/foundation.dart';
import 'package:silabilandia/domain/syllabifier.dart';

@immutable
class Highlight {
  const Highlight(this.text, {required this.hit});

  final String text;
  final bool hit;

  @override
  bool operator ==(Object other) =>
      other is Highlight && other.text == text && other.hit == hit;

  @override
  int get hashCode => Object.hash(text, hit);

  @override
  String toString() => 'Highlight($text, hit: $hit)';
}

const _accented = 'áàäéèëíìïóòöúùüÁÀÄÉÈËÍÌÏÓÒÖÚÙÜ';
const _plain = 'aaaeeeiiiooouuuaaaeeeiiiooouuu';

/// Minúsculas y sin tildes en vocales; la ñ se conserva distinta de la n.
String foldSyllable(String s) {
  final b = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    final i = _accented.indexOf(c);
    b.write(i >= 0 ? _plain[i] : c);
  }
  return b.toString();
}

/// Parte [word] en sílabas y marca las que pertenecen a [levelSyllables]
/// (sin tildes ni mayúsculas). Un nivel de una sola vocal no resalta.
List<Highlight> highlightSyllables(String word, List<String> levelSyllables) {
  if (levelSyllables.isEmpty ||
      (levelSyllables.length < 2 && levelSyllables.first.length == 1)) {
    return [Highlight(word, hit: false)];
  }
  final targets = levelSyllables.map(foldSyllable).toSet();
  return [
    for (final s in syllabify(word))
      Highlight(s, hit: targets.contains(foldSyllable(s))),
  ];
}
