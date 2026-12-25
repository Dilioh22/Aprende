import 'dart:math';

import 'package:silabilandia/domain/book.dart';

/// Palabras de una ronda de la pizarra.
const kBoardWords = 5;

/// Letras de la palabra más larga: con más, las casillas quedan muy chicas en
/// un teléfono.
const kBoardMaxLetters = 6;

/// Las primeras palabras de la ronda muestran la letra tenue en cada casilla.
const kBoardGuidedWords = 2;

/// Sin tilde en los datos ("maní"): aquí se escribe letra por letra, así que
/// no se puede usar hasta corregirla.
const _misspelled = {'mani'};

/// Letras de sobra: las más comunes, para que no haya que descartar rarezas.
const _extras = 'aeioulmnpstdrbcfg';

/// Letras que pueden sonar igual: nunca se ofrecen juntas, porque el niño que
/// se guía por el sonido no podría saber cuál va.
const _soundAlike = ['bv', 'cskzq', 'gj', 'yll', 'aá', 'eé', 'ií', 'oó', 'uúü'];

/// Si [word] se puede armar en la pizarra.
bool fitsBoard(String word) =>
    word.length >= 3 &&
    word.length <= kBoardMaxLetters &&
    !word.contains(' ') &&
    !_misspelled.contains(word);

/// Elige las palabras de una ronda entre los [levels] ya abiertos, de la más
/// corta a la más larga. Dos salen del último nivel, que es el que se está
/// aprendiendo.
List<String> boardWords(List<Level> levels, Random random) {
  List<String> pick(Iterable<Level> from) =>
      {for (final l in from) ...l.palabrasConImagen.where(fitsBoard)}.toList()
        ..shuffle(random);

  if (levels.isEmpty) return const [];
  final words = {...pick([levels.last]).take(2)};
  for (final w in pick(levels)) {
    if (words.length == kBoardWords) break;
    words.add(w);
  }
  return words.toList()..sort((a, b) => a.length.compareTo(b.length));
}

/// Fichas de [word] revueltas, con [extra] letras que no van.
List<String> boardTiles(String word, Random random, {int extra = 0}) {
  final letters = word.split('');
  final banned = {
    ...letters,
    for (final group in _soundAlike)
      if (letters.any(group.contains)) ...group.split(''),
  };
  final others = _extras.split('').where((l) => !banned.contains(l)).toList()
    ..shuffle(random);
  final tiles = [...letters, ...others.take(extra)];
  // Que no salga ya armada.
  do {
    tiles.shuffle(random);
  } while (tiles.take(letters.length).join() == word);
  return tiles;
}
