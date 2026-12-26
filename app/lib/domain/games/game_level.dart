import 'package:flutter/foundation.dart';

/// Progreso de Juegos en la base: como si fuera otro libro.
const gamesBookId = 'juegos';

/// Lo que se ha trazado, letra por letra ("a", "ñ", "7").
const traceBookId = 'trazar';

enum Game {
  memoria('Memoria'),
  rompecabezas('Rompecabezas'),
  logica('Lógica'),
  letra('Letra inicial'),
  emociones('Emociones');

  const Game(this.title);

  final String title;

  /// Aquí equivocarse es parte del juego y no quita estrellas: en la memoria
  /// nadie sabe dónde está cada carta y sentir no tiene una sola respuesta.
  bool get alwaysThreeStars => this != logica && this != letra;
}

/// Qué se practica en un nivel.
sealed class GameSpec {
  const GameSpec();
}

enum MemoryKind { dibujos, numeros, letras }

class MemorySpec extends GameSpec {
  const MemorySpec(this.kind, this.pairs);

  final MemoryKind kind;
  final int pairs;
}

class PuzzleSpec extends GameSpec {
  const PuzzleSpec(this.columns, this.rows, this.rounds, {this.ghost = true});

  final int columns;
  final int rows;
  final int rounds;

  /// Deja ver el dibujo muy claro en el tablero.
  final bool ghost;
}

/// "¿Qué sigue?": cada patrón es una lista de posiciones ("AAB" = 0, 0, 1).
class SeriesSpec extends GameSpec {
  const SeriesSpec(this.patterns);

  final List<String> patterns;
}

class ShadowSpec extends GameSpec {
  const ShadowSpec(this.count);

  final int count;
}

class OddSpec extends GameSpec {
  const OddSpec({required this.byGroup});

  /// Falso: tres iguales y uno distinto. Verdadero: tres de un mismo grupo
  /// (frutas, animales o figuras) y uno de otro.
  final bool byGroup;
}

enum SortBy { color, forma, tamano, grupo }

class SortSpec extends GameSpec {
  const SortSpec(this.by);

  final SortBy by;
}

/// "¿Con qué letra empieza?", con la sombra del dibujo.
class FirstLetterSpec extends GameSpec {
  const FirstLetterSpec({
    required this.vowels,
    required this.consonants,
    required this.options,
  });

  final bool vowels;
  final bool consonants;
  final int options;
}

class MeetEmotionsSpec extends GameSpec {
  const MeetEmotionsSpec();
}

class PickEmotionSpec extends GameSpec {
  const PickEmotionSpec(this.options);

  final int options;
}

/// Una mitad de las situaciones ([part] 0 o 1).
class SituationsSpec extends GameSpec {
  const SituationsSpec(this.part);

  final int part;
}

@immutable
class GameLevel {
  const GameLevel(this.id, this.game, this.label, this.spec);

  final String id;
  final Game game;

  /// Lo que se lee en la tarjeta del nivel.
  final String label;
  final GameSpec spec;
}

const List<GameLevel> gameLevels = [
  GameLevel(
    'mem-dibujos-3',
    Game.memoria,
    'Dibujos · 3 parejas',
    MemorySpec(MemoryKind.dibujos, 3),
  ),
  GameLevel(
    'mem-dibujos-6',
    Game.memoria,
    'Dibujos · 6 parejas',
    MemorySpec(MemoryKind.dibujos, 6),
  ),
  GameLevel(
    'mem-dibujos-8',
    Game.memoria,
    'Dibujos · 8 parejas',
    MemorySpec(MemoryKind.dibujos, 8),
  ),
  GameLevel(
    'mem-numeros-3',
    Game.memoria,
    'Números · 3 parejas',
    MemorySpec(MemoryKind.numeros, 3),
  ),
  GameLevel(
    'mem-numeros-6',
    Game.memoria,
    'Números · 6 parejas',
    MemorySpec(MemoryKind.numeros, 6),
  ),
  GameLevel(
    'mem-numeros-8',
    Game.memoria,
    'Números · 8 parejas',
    MemorySpec(MemoryKind.numeros, 8),
  ),
  GameLevel(
    'mem-letras-3',
    Game.memoria,
    'Letras · 3 parejas',
    MemorySpec(MemoryKind.letras, 3),
  ),
  GameLevel(
    'mem-letras-6',
    Game.memoria,
    'Letras · 6 parejas',
    MemorySpec(MemoryKind.letras, 6),
  ),
  GameLevel(
    'mem-letras-8',
    Game.memoria,
    'Letras · 8 parejas',
    MemorySpec(MemoryKind.letras, 8),
  ),
  //
  GameLevel('rompe-4', Game.rompecabezas, '4 piezas', PuzzleSpec(2, 2, 3)),
  GameLevel('rompe-6', Game.rompecabezas, '6 piezas', PuzzleSpec(2, 3, 2)),
  GameLevel('rompe-9', Game.rompecabezas, '9 piezas', PuzzleSpec(3, 3, 2)),
  GameLevel(
    'rompe-12',
    Game.rompecabezas,
    '12 piezas',
    PuzzleSpec(3, 4, 1, ghost: false),
  ),
  //
  GameLevel('serie-1', Game.logica, '¿Qué sigue? · fácil', SeriesSpec(['AB'])),
  GameLevel(
    'serie-2',
    Game.logica,
    '¿Qué sigue? · medio',
    SeriesSpec(['AAB', 'ABB']),
  ),
  GameLevel(
    'serie-3',
    Game.logica,
    '¿Qué sigue? · difícil',
    SeriesSpec(['ABC', 'AABB']),
  ),
  GameLevel('sombra-3', Game.logica, 'Sombras · 3', ShadowSpec(3)),
  GameLevel('sombra-4', Game.logica, 'Sombras · 4', ShadowSpec(4)),
  GameLevel('sombra-5', Game.logica, 'Sombras · 5', ShadowSpec(5)),
  GameLevel(
    'intruso-1',
    Game.logica,
    'El que no es igual',
    OddSpec(byGroup: false),
  ),
  GameLevel(
    'intruso-2',
    Game.logica,
    'El que no es del grupo',
    OddSpec(byGroup: true),
  ),
  GameLevel(
    'clasifica-color',
    Game.logica,
    'Agrupa por color',
    SortSpec(SortBy.color),
  ),
  GameLevel(
    'clasifica-forma',
    Game.logica,
    'Agrupa por forma',
    SortSpec(SortBy.forma),
  ),
  GameLevel(
    'clasifica-tamano',
    Game.logica,
    'Agrupa por tamaño',
    SortSpec(SortBy.tamano),
  ),
  GameLevel(
    'clasifica-grupo',
    Game.logica,
    'Agrupa frutas y animales',
    SortSpec(SortBy.grupo),
  ),
  //
  GameLevel(
    'letra-vocales',
    Game.letra,
    'Vocales',
    FirstLetterSpec(vowels: true, consonants: false, options: 3),
  ),
  GameLevel(
    'letra-consonantes',
    Game.letra,
    'Consonantes',
    FirstLetterSpec(vowels: false, consonants: true, options: 3),
  ),
  GameLevel(
    'letra-todas',
    Game.letra,
    'Todas',
    FirstLetterSpec(vowels: true, consonants: true, options: 4),
  ),
  //
  GameLevel(
    'emo-conocer',
    Game.emociones,
    'Conoce las emociones',
    MeetEmotionsSpec(),
  ),
  GameLevel(
    'emo-tocar-2',
    Game.emociones,
    'Busca la cara · 2',
    PickEmotionSpec(2),
  ),
  GameLevel(
    'emo-tocar-4',
    Game.emociones,
    'Busca la cara · 4',
    PickEmotionSpec(4),
  ),
  GameLevel(
    'emo-pasa-1',
    Game.emociones,
    '¿Cómo se siente? · 1',
    SituationsSpec(0),
  ),
  GameLevel(
    'emo-pasa-2',
    Game.emociones,
    '¿Cómo se siente? · 2',
    SituationsSpec(1),
  ),
];

GameLevel? gameLevelById(String id) =>
    gameLevels.where((l) => l.id == id).firstOrNull;

List<GameLevel> gameLevelsOf(Game game) => [
  for (final l in gameLevels)
    if (l.game == game) l,
];

/// El nivel que sigue dentro del mismo juego (null en el último).
GameLevel? nextGameLevel(GameLevel level) {
  final all = gameLevelsOf(level.game);
  final at = all.indexOf(level);
  return at + 1 < all.length ? all[at + 1] : null;
}
