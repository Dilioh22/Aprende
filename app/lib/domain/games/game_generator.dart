import 'dart:math';

import 'package:silabilandia/domain/games/emotion.dart';
import 'package:silabilandia/domain/games/game_activity.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/games/letter_names.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/domain/math/number_words.dart';

/// Dibujos de los rompecabezas. Se eligieron grandes y con varios colores,
/// para que cada pieza tenga algo que la distinga.
const kPuzzlePictures = [
  PuzzlePicture('casa'),
  PuzzlePicture('barco'),
  PuzzlePicture('elefante'),
  PuzzlePicture('mariposa'),
  PuzzlePicture('loro'),
  PuzzlePicture('pastel'),
  PuzzlePicture('perro'),
  PuzzlePicture('payaso'),
  PuzzlePicture('gallina'),
  PuzzlePicture('bicicleta'),
  PuzzlePicture('coche'),
  PuzzlePicture('mago'),
  PuzzlePicture('molino'),
  PuzzlePicture('iglesia'),
  PuzzlePicture('cangrejo'),
  PuzzlePicture('toro'),
];

const _animals = [MathItem.pato, MathItem.pez];
const _fruits = [MathItem.manzana, MathItem.fresa];
const _shapes = [
  MathItem.circulo,
  MathItem.cuadrado,
  MathItem.triangulo,
  MathItem.rectangulo,
];

/// Palabras con dibujo recortado para "¿Con qué letra empieza?". Quedan fuera
/// las de dígrafo (llama, chivo, quetzal) y las de h, que no suena.
const kLetterWords = [
  LetterWord('oso', figure: 'v'),
  LetterWord('estrella', figure: 'es'),
  LetterWord('ancla', figure: 'an'),
  LetterWord('ardilla', figure: 'ar'),
  LetterWord('alce', figure: 'al'),
  LetterWord('avestruz', figure: 'ez'),
  LetterWord('embudo', figure: 'em'),
  LetterWord('mono', figure: 'm'),
  LetterWord('pato', figure: 'p'),
  LetterWord('sapo', figure: 's'),
  LetterWord('león', figure: 'l'),
  LetterWord('nube', figure: 'n'),
  LetterWord('tortuga', figure: 't'),
  LetterWord('delfín', figure: 'd'),
  LetterWord('ratón', figure: 'r'),
  LetterWord('caballo', figure: 'c'),
  LetterWord('vaca', figure: 'vv'),
  LetterWord('ballena', figure: 'b'),
  LetterWord('gato', figure: 'g'),
  LetterWord('foca', figure: 'f'),
  LetterWord('zorro', figure: 'z'),
  LetterWord('taxi', figure: 'xi'),
  LetterWord('rey', figure: 'ey'),
  LetterWord('dragón', figure: 'dr'),
  LetterWord('flamenco', figure: 'fl'),
  LetterWord('tren', figure: 'tr'),
  LetterWord('manzana', item: MathItem.manzana),
  LetterWord('fresa', item: MathItem.fresa),
  LetterWord('pelota', item: MathItem.pelota),
  LetterWord('pez', item: MathItem.pez),
];

const _vowels = ['a', 'e', 'i', 'o', 'u'];
const _consonants = [
  'b', 'c', 'd', 'f', 'g', 'l', 'm', 'n', 'p', 'r', 's', 't', 'v', 'z', //
];

/// Letras que suenan igual al empezar una palabra: nunca salen juntas como
/// opciones, porque de oído las dos valdrían.
const _sameSound = [
  {'b', 'v'},
  {'c', 's', 'z', 'k', 'q'},
  {'g', 'j'},
];

bool _confusable(String a, String b) =>
    _sameSound.any((s) => s.contains(a) && s.contains(b));

/// Crea los ejercicios de un nivel de Juegos.
class GameGenerator {
  GameGenerator([Random? random]) : _r = random ?? Random();

  final Random _r;

  List<GameActivity> generate(GameLevel level) => switch (level.spec) {
    final MemorySpec s => [_memory(s)],
    final PuzzleSpec s => _puzzles(s),
    final SeriesSpec s => [
      for (var i = 0; i < 5; i++) _series(s.patterns[i % s.patterns.length]),
    ],
    final ShadowSpec s => _shadows(s.count),
    final OddSpec s => [
      for (var i = 0; i < 5; i++) _odd(byGroup: s.byGroup),
    ],
    final SortSpec s => [_sort(s.by), _sort(s.by)],
    final FirstLetterSpec s => _firstLetters(s),
    MeetEmotionsSpec() => [
      for (final (i, e) in Emotion.values.indexed)
        MeetEmotionGame(e, EmotionActor.values[i.isEven ? 0 : 2]),
    ],
    final PickEmotionSpec s => _pickEmotions(s.options),
    final SituationsSpec s => _situations(s.part),
  };

  List<T> _some<T>(Iterable<T> from, int n) =>
      (from.toList()..shuffle(_r)).take(n).toList();

  T _one<T>(List<T> from) => from[_r.nextInt(from.length)];

  MemoryGame _memory(MemorySpec s) {
    final cards = switch (s.kind) {
      MemoryKind.dibujos => [
        for (final (i, item) in _some(MathItem.values, s.pairs).indexed)
          for (var k = 0; k < 2; k++)
            GameCard(
              pair: i,
              face: ItemFace(item),
              spoken: item.singular,
              label: item.singular,
            ),
      ],
      MemoryKind.numeros => [
        for (final n in _some(List.generate(8, (i) => i + 1), s.pairs)) ...[
          GameCard(
            pair: n,
            face: NumberFace(n),
            spoken: numberWord(n),
            label: 'número $n',
          ),
          _countCard(n),
        ],
      ],
      MemoryKind.letras => [
        for (final (i, l) in _some(const [
          // Sin las que se ven igual en grande y en chica, ni la i, que en
          // mayúscula parece una ele.
          'a', 'b', 'd', 'e', 'f', 'g', 'h', 'l', 'm', 'n', //
          'ñ', 'q', 'r', 't',
        ], s.pairs).indexed)
          for (final shown in [l.toUpperCase(), l])
            GameCard(
              pair: i,
              face: LetterFace(shown),
              spoken: sayLetter(l),
              label:
                  '${kLetterNames[l]} '
                  '${shown == l ? 'minúscula' : 'mayúscula'}',
            ),
      ],
    };
    return MemoryGame(cards..shuffle(_r));
  }

  GameCard _countCard(int n) {
    final item = _one(const [
      MathItem.manzana,
      MathItem.estrella,
      MathItem.pelota,
      MathItem.pato,
      MathItem.fresa,
      MathItem.pez,
    ]);
    return GameCard(
      pair: n,
      face: CountFace(item, n),
      spoken: numberWord(n),
      label: item.cantidad(n),
    );
  }

  List<PuzzleGame> _puzzles(PuzzleSpec s) => [
    for (final p in _some(kPuzzlePictures, s.rounds))
      PuzzleGame(
        picture: p,
        columns: s.columns,
        rows: s.rows,
        ghost: s.ghost,
        order: List.generate(s.columns * s.rows, (i) => i)..shuffle(_r),
        seed: _r.nextInt(1 << 16),
      ),
  ];

  SeriesGame _series(String pattern) {
    final kinds = pattern.codeUnits.toSet().length;
    // Dos dibujos parecidos harían dudar del patrón.
    final items = _some(_distinct, max(kinds, 3));
    final row = [
      for (var i = 0; i < 6; i++)
        items[pattern.codeUnitAt(i % pattern.length) - 65],
    ];
    // Se muestra lo suficiente para ver el patrón dos veces casi completo.
    final answer = row.removeLast();
    return SeriesGame(row, answer, items..shuffle(_r));
  }

  /// Dibujos que se distinguen de un vistazo, también por su sombra: sin
  /// pelota (parece un círculo) ni rectángulo (parece un cuadrado).
  static final List<MathItem> _distinct = [
    for (final i in MathItem.values)
      if (i != MathItem.pelota && i != MathItem.rectangulo) i,
  ];

  List<ShadowGame> _shadows(int count) => [
    for (final item in _some(_distinct, 5))
      ShadowGame(
        item,
        [
          item,
          ..._some(_distinct.where((o) => o != item), count - 1),
        ]..shuffle(_r),
      ),
  ];

  OddGame _odd({required bool byGroup}) {
    if (!byGroup) {
      final [same, odd] = _some(_distinct, 2);
      final at = _r.nextInt(4);
      return OddGame(
        [for (var i = 0; i < 4; i++) i == at ? odd : same],
        at,
        byGroup: false,
      );
    }
    final groups = _some([_animals, _fruits, _shapes], 2);
    final common = groups[0].length >= 3
        ? _some(groups[0], 3)
        : [...groups[0], _one(groups[0])];
    final odd = _one(groups[1]);
    final items = [...common, odd]..shuffle(_r);
    return OddGame(items, items.indexOf(odd), byGroup: true);
  }

  SortGame _sort(SortBy by) {
    final bins = switch (by) {
      SortBy.color => [
        for (final (i, t) in _some(Tint.values, 2).indexed)
          SortItem(MathItem.circulo, tint: t, bin: i),
      ],
      SortBy.forma => [
        for (final (i, s) in _some(const [
          MathItem.circulo,
          MathItem.cuadrado,
          MathItem.triangulo,
          MathItem.estrella,
          MathItem.corazon,
        ], 2).indexed)
          SortItem(s, bin: i),
      ],
      SortBy.tamano => () {
        final item = _one(_distinct);
        return [SortItem(item), SortItem(item, big: false, bin: 1)];
      }(),
      SortBy.grupo => [
        SortItem(_one(_fruits)),
        SortItem(_one(_animals), bin: 1),
      ],
    };
    SortItem make(SortItem bin) => switch (by) {
      SortBy.color => SortItem(
        _one([..._shapes, MathItem.estrella, MathItem.corazon]),
        tint: bin.tint,
        bin: bin.bin,
      ),
      SortBy.forma => SortItem(
        bin.item,
        tint: _one(Tint.values),
        bin: bin.bin,
      ),
      SortBy.tamano => bin,
      SortBy.grupo => SortItem(
        _one(bin.bin == 0 ? _fruits : _animals),
        bin: bin.bin,
      ),
    };
    // De dos a cuatro en cada canasta, para que no baste con alternar.
    final left = 2 + _r.nextInt(2);
    return SortGame(
      by,
      bins,
      [
        for (var i = 0; i < 5; i++) make(bins[i < left ? 0 : 1]),
      ]..shuffle(_r),
    );
  }

  List<FirstLetterGame> _firstLetters(FirstLetterSpec s) {
    bool isVowel(LetterWord w) => _vowels.contains(w.letter);
    final words = <LetterWord>[];
    // Letras distintas mientras se pueda: hay pocas vocales con dibujo.
    final pool = _some(
      kLetterWords.where((w) => isVowel(w) ? s.vowels : s.consonants),
      kLetterWords.length,
    );
    for (final fresh in [true, false]) {
      for (final w in pool) {
        if (words.length == 6 || words.contains(w)) continue;
        if (fresh && words.any((o) => o.letter == w.letter)) continue;
        words.add(w);
      }
    }
    final letters = [
      if (s.vowels) ..._vowels,
      if (s.consonants) ..._consonants,
    ];
    return [
      for (final w in words)
        FirstLetterGame(w, _letterOptions(w, letters, s.options)),
    ];
  }

  List<String> _letterOptions(LetterWord w, List<String> letters, int n) {
    final out = [w.letter];
    for (final l in _some(letters, letters.length)) {
      if (out.length == n) break;
      if (out.contains(l) || out.any((o) => _confusable(o, l))) continue;
      out.add(l);
    }
    return out..shuffle(_r);
  }

  List<PickEmotionGame> _pickEmotions(int options) => [
    for (final e in _some(Emotion.values, 6))
      PickEmotionGame(
        e,
        [e, ..._some(Emotion.values.where((o) => o != e), options - 1)]
          ..shuffle(_r),
        _one(EmotionActor.values),
      ),
  ];

  List<SituationGame> _situations(int part) {
    final half = kSituations.length ~/ 2;
    return [
      for (final s in _some(kSituations.skip(part * half).take(half), half))
        SituationGame(s, _situationOptions(s), _one(EmotionActor.values)),
    ];
  }

  /// Tres caras: una o dos que valen y al menos una que no.
  List<Emotion> _situationOptions(Situation s) {
    final good = _some(s.feels, 1 + _r.nextInt(min(2, s.feels.length)));
    final other = Emotion.values.where((e) => !s.feels.contains(e));
    return [...good, ..._some(other, 3 - good.length)]..shuffle(_r);
  }
}
