import 'package:flutter/foundation.dart';
import 'package:silabilandia/domain/games/emotion.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/math/math_item.dart';

/// Lo que se ve en una carta de memoria.
@immutable
sealed class CardFace {
  const CardFace();
}

class ItemFace extends CardFace {
  const ItemFace(this.item);

  final MathItem item;
}

class NumberFace extends CardFace {
  const NumberFace(this.number);

  final int number;
}

class CountFace extends CardFace {
  const CountFace(this.item, this.number);

  final MathItem item;
  final int number;
}

class LetterFace extends CardFace {
  const LetterFace(this.letter);

  final String letter;
}

@immutable
class GameCard {
  const GameCard({
    required this.pair,
    required this.face,
    required this.spoken,
    required this.label,
  });

  /// Las dos cartas de una pareja comparten este número.
  final int pair;
  final CardFace face;

  /// Lo que se oye al destaparla.
  final String spoken;

  /// Lo que lee el lector de pantalla.
  final String label;
}

/// Dibujo de un rompecabezas: su palabra (que se dice al terminar) y su clip.
@immutable
class PuzzlePicture {
  const PuzzlePicture(this.word, [String? asset]) : _asset = asset;

  final String word;
  final String? _asset;

  String get asset => 'assets/palabras3d/${_asset ?? word}.webp';
}

/// Colores con que se tiñen las figuras de "Agrupa por color".
enum Tint { rojo, azul, amarillo, verde }

/// Objeto de una canasta: puede ir teñido y ser grande o chico.
@immutable
class SortItem {
  const SortItem(this.item, {this.tint, this.big = true, this.bin = 0});

  final MathItem item;
  final Tint? tint;
  final bool big;

  /// Canasta donde va.
  final int bin;
}

/// Palabra con su dibujo recortado (sin fondo), del que se ve la sombra.
@immutable
class LetterWord {
  const LetterWord(this.word, {this.figure, this.item});

  final String word;

  /// Nivel del personaje en `assets/figuras/`.
  final String? figure;
  final MathItem? item;

  String get letter => word[0];
}

sealed class GameActivity {
  const GameActivity();
}

class MemoryGame extends GameActivity {
  const MemoryGame(this.cards);

  final List<GameCard> cards;
}

class PuzzleGame extends GameActivity {
  const PuzzleGame({
    required this.picture,
    required this.columns,
    required this.rows,
    required this.ghost,
    required this.order,
    required this.seed,
  });

  final PuzzlePicture picture;
  final int columns;
  final int rows;
  final bool ghost;

  /// Orden de las piezas en la bandeja.
  final List<int> order;

  /// Decide hacia dónde salen las lengüetas.
  final int seed;
}

class SeriesGame extends GameActivity {
  const SeriesGame(this.shown, this.answer, this.options);

  final List<MathItem> shown;
  final MathItem answer;
  final List<MathItem> options;
}

class ShadowGame extends GameActivity {
  const ShadowGame(this.item, this.options);

  final MathItem item;
  final List<MathItem> options;
}

class OddGame extends GameActivity {
  const OddGame(this.items, this.odd, {required this.byGroup});

  final List<MathItem> items;

  /// Posición del que no va.
  final int odd;
  final bool byGroup;
}

class SortGame extends GameActivity {
  const SortGame(this.by, this.bins, this.items);

  final SortBy by;

  /// Muestra que identifica cada canasta.
  final List<SortItem> bins;
  final List<SortItem> items;
}

class FirstLetterGame extends GameActivity {
  const FirstLetterGame(this.word, this.options);

  final LetterWord word;
  final List<String> options;
}

class MeetEmotionGame extends GameActivity {
  const MeetEmotionGame(this.emotion, this.actor);

  final Emotion emotion;
  final EmotionActor actor;
}

class PickEmotionGame extends GameActivity {
  const PickEmotionGame(this.target, this.options, this.actor);

  final Emotion target;
  final List<Emotion> options;
  final EmotionActor actor;
}

class SituationGame extends GameActivity {
  const SituationGame(this.situation, this.options, this.actor);

  final Situation situation;
  final List<Emotion> options;
  final EmotionActor actor;
}
