import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:silabilandia/core/letras/letras_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/word_image_button.dart';
import 'package:silabilandia/domain/board_round.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/syllabifier.dart';
import 'package:silabilandia/features/board/board_solids.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/solvable.dart';

/// 'Arma la palabra' dura 1,5 s (más margen).
const _kInstructionWait = Duration(milliseconds: 1900);

/// Lo que se espera a que suene la última sílaba antes de decir la palabra.
const _kSyllableTime = Duration(milliseconds: 1000);

/// La palabra completa y un momento para mirar la pizarra terminada.
const _kWordTime = Duration(milliseconds: 1800);

/// Inclinación de reposo de la pizarra y de las fichas.
const _kBoardTilt = -.16;
const _kTileTilt = -.34;

/// Una palabra en la pizarra: se arrastra cada ficha a su casilla (o se toca,
/// y va sola a la primera casilla que le sirve).
class BoardGame extends StatefulWidget {
  const BoardGame({
    required this.book,
    required this.word,
    required this.guided,
    required this.speech,
    required this.onDone,
    this.sayInstruction = false,
    super.key,
  });

  final Book book;
  final String word;

  /// Cada casilla muestra tenue su letra y no hay fichas de sobra.
  final bool guided;

  /// Dice "Arma la palabra" antes de la palabra.
  final bool sayInstruction;
  final SpeechService speech;
  final VoidCallback onDone;

  @override
  State<BoardGame> createState() => _BoardGameState();
}

/// Una ficha y su movimiento.
class _Tile {
  _Tile(this.letter);

  final String letter;

  /// Centro, en coordenadas del juego (nulo hasta el primer cuadro).
  Offset? at;
  Offset speed = Offset.zero;

  /// Giro por el movimiento, y de 0 a 1 cuánto está levantada y cuánto ha
  /// tomado el tamaño de la casilla.
  Offset turn = Offset.zero;
  double lift = 0;
  double fit = 0;

  int? slot;
  bool dragging = false;
  bool wrong = false;
}

class _BoardGameState extends State<BoardGame>
    with SingleTickerProviderStateMixin {
  late final List<String> _letters = widget.word.split('');
  late final List<_Tile> _tiles = [
    for (final l in boardTiles(
      widget.word,
      Random(),
      extra: widget.guided ? 0 : 2,
    ))
      _Tile(l),
  ];

  /// Ficha colocada en cada casilla.
  late final List<_Tile?> _slots = List.filled(_letters.length, null);

  /// Casillas que muestran su letra (todas si es guiada; si no, tras fallar).
  late final Set<int> _hints = {
    if (widget.guided)
      for (var i = 0; i < _letters.length; i++) i,
  };

  /// Primera casilla de cada sílaba y la que sigue a la última.
  late final List<(int, int, String)> _syllables = () {
    var from = 0;
    return [
      for (final s in syllabify(widget.word)) (from, from += s.length, s),
    ];
  }();

  final _boardKey = GlobalKey();
  final _frame = ValueNotifier(0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _boardTurn = 0;
  late _Layout _layout;
  bool _still = false;
  bool _solved = false;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    if (widget.sayInstruction) {
      _say(kBuildWord);
      _later(_kInstructionWait, _sayWord);
    } else {
      _sayWord();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _cancelTimers();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _cancelTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  void _later(Duration wait, VoidCallback action) =>
      _timers.add(Timer(wait, action));

  void _say(String text) => unawaited(widget.speech.speak(text));

  void _sayWord() => _say(widget.word);

  // Movimiento ---------------------------------------------------------------

  Offset _targetOf(int i) {
    final slot = _tiles[i].slot;
    return slot == null
        ? _layout.homes[i]
        : _layout.slotCenter(slot, _boardTurn);
  }

  /// Pone todo en marcha hasta que las fichas lleguen a su sitio.
  void _wake() {
    if (_still) {
      for (final (i, t) in _tiles.indexed) {
        if (!t.dragging) t.at = _targetOf(i);
        t
          ..speed = Offset.zero
          ..turn = Offset.zero
          ..lift = t.dragging ? 1 : 0
          ..fit = t.slot == null ? 0 : 1;
      }
      _frame.value++;
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      unawaited(_ticker.start());
    }
  }

  void _tick(Duration now) {
    // Con tope: tras una pausa las fichas no deben salir disparadas.
    final dt = min(.032, (now - _last).inMicroseconds / 1e6);
    _last = now;
    if (dt <= 0) return;
    double ease(double from, double to, double rate) =>
        from + (to - from) * (1 - exp(-rate * dt));

    final held = _tiles.where((t) => t.dragging).firstOrNull;
    final lean = held?.at == null
        ? 0.0
        : ((held!.at!.dx / _layout.size.width - .5) * .24).clamp(-.12, .12);
    _boardTurn = ease(_boardTurn, lean, 7);
    var moving = held != null || (_boardTurn - lean).abs() > .001;

    for (final (i, t) in _tiles.indexed) {
      if (t.dragging) {
        // La velocidad del dedo se apaga sola si se queda quieto.
        t.speed *= exp(-9 * dt);
      } else {
        // Resorte con un rebote pequeño, en dos pasos para que sea estable.
        for (var k = 0; k < 2; k++) {
          final h = dt / 2;
          final pull = (_targetOf(i) - t.at!) * 210 - t.speed * 21;
          t.speed += pull * h;
          t.at = t.at! + t.speed * h;
        }
        final off = (_targetOf(i) - t.at!).distance;
        if (off < .3 && t.speed.distance < 6) {
          t
            ..at = _targetOf(i)
            ..speed = Offset.zero;
        } else {
          moving = true;
        }
      }
      final turn = Offset(
        (-t.speed.dy / 1500).clamp(-.45, .45),
        (t.speed.dx / 1100).clamp(-.6, .6),
      );
      t
        ..turn = Offset(ease(t.turn.dx, turn.dx, 14), ease(t.turn.dy, turn.dy, 14))
        ..lift = ease(t.lift, t.dragging ? 1 : 0, 14)
        ..fit = ease(t.fit, t.slot == null ? 0 : 1, 12);
      if (t.turn.distance > .004 ||
          (!t.dragging && t.lift > .004) ||
          (t.fit - (t.slot == null ? 0 : 1)).abs() > .004) {
        moving = true;
      }
    }
    if (!moving) _ticker.stop();
    _frame.value++;
  }

  /// Salto de las fichas de las casillas [from] a [to], en ola.
  void _hop(int from, int to) {
    if (_still) return;
    for (var i = from; i < to; i++) {
      _later(Duration(milliseconds: 90 * (i - from)), () {
        _slots[i]?.speed += const Offset(0, -520);
        _wake();
      });
    }
  }

  // Juego --------------------------------------------------------------------

  void _dragStart(_Tile t) {
    if (_solved || t.slot != null) return;
    setState(() => t.dragging = true);
    unawaited(HapticFeedback.selectionClick());
    _wake();
  }

  void _dragMove(_Tile t, DragUpdateDetails d) {
    if (!t.dragging) return;
    final size = _layout.size;
    final next = t.at! + d.delta;
    t
      ..at = Offset(next.dx.clamp(0, size.width), next.dy.clamp(0, size.height))
      ..speed = t.speed * .8 + d.delta * 14;
    _wake();
    final over = _slotUnder(t);
    if (over != _over) setState(() => _over = over);
  }

  int? _over;

  /// Casilla libre más cercana a la ficha si está sobre la pizarra.
  int? _slotUnder(_Tile t) {
    if (!_layout.board.inflate(_layout.tile * .4).contains(t.at!)) return null;
    int? best;
    var distance = double.infinity;
    for (var i = 0; i < _slots.length; i++) {
      if (_slots[i] != null) continue;
      final d = (_layout.slotCenter(i, _boardTurn) - t.at!).distance;
      if (d < distance) {
        distance = d;
        best = i;
      }
    }
    return best;
  }

  void _dragEnd(_Tile t) {
    if (!t.dragging) return;
    final slot = _slotUnder(t);
    setState(() {
      t.dragging = false;
      _over = null;
    });
    // Soltarla fuera de la pizarra no es un error: solo vuelve a la mesa.
    if (slot != null) _try(t, slot);
    _wake();
  }

  void _tap(_Tile t) {
    if (_solved || t.slot != null) return;
    final free = [
      for (var i = 0; i < _slots.length; i++)
        if (_slots[i] == null) i,
    ];
    _try(
      t,
      free.firstWhere((i) => _letters[i] == t.letter, orElse: () => free.first),
    );
    _wake();
  }

  void _try(_Tile t, int slot) {
    // Si el niño ya juega, no se le corta la voz con la instrucción.
    _cancelTimers();
    if (_letters[slot] != t.letter) {
      unawaited(HapticFeedback.mediumImpact());
      _say(kTryAgain);
      setState(() {
        for (final other in _tiles) {
          other.wrong = other == t;
        }
        _hints.add(slot);
      });
      if (!_still) t.speed += const Offset(900, 0);
      _later(kWrongFlash, () => setState(() => t.wrong = false));
      return;
    }
    unawaited(HapticFeedback.lightImpact());
    setState(() {
      for (final other in _tiles) {
        other.wrong = false;
      }
      t.slot = slot;
      _slots[slot] = t;
      _solved = !_slots.contains(null);
    });
    final (from, to, syllable) = _syllables.firstWhere((s) => slot < s.$2);
    final complete = _slots.sublist(from, to).every((s) => s != null);
    if (complete) {
      _say(syllable);
      if (!_solved) _hop(from, to);
    }
    if (_solved) _finish();
  }

  void _finish() {
    // Una palabra de una sola sílaba ya se dijo entera.
    final wait = _syllables.length > 1 ? _kSyllableTime : Duration.zero;
    _later(wait, () {
      if (_syllables.length > 1) _sayWord();
      _hop(0, _slots.length);
      final board = _boardKey.currentContext;
      if (board != null) burstConfetti(board, count: 12);
    });
    _later(wait + _kWordTime, widget.onDone);
  }

  // Dibujo -------------------------------------------------------------------

  Widget _tileView(int i) {
    final t = _tiles[i];
    final vowel = 'aeiouáéíóúü'.contains(t.letter);
    final color = t.wrong
        ? Tokens.danger
        : _solved && t.slot != null
        ? Tokens.success
        : vowel
        ? Tokens.boardVowel
        : Tokens.boardConsonant;
    final size = _layout.tile;
    final matrix = solidMatrix(
      _kTileTilt + t.turn.dx,
      t.turn.dy,
      scale:
          1 + (_layout.slot / size - 1) * t.fit + .16 * t.lift,
    );
    return Positioned(
      key: ValueKey(i),
      left: t.at!.dx - size / 2,
      top: t.at!.dy - size / 2,
      width: size,
      height: size,
      child: IgnorePointer(
        ignoring: _solved || t.slot != null,
        child: Semantics(
          button: t.slot == null,
          label: 'Letra ${t.letter}',
          excludeSemantics: true,
          onTap: t.slot == null ? () => _tap(t) : null,
          child: GestureDetector(
            key: Key('tile-$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _tap(t),
            // Sigue al dedo desde donde se apoyó.
            dragStartBehavior: DragStartBehavior.down,
            onPanStart: (_) => _dragStart(t),
            onPanUpdate: (d) => _dragMove(t, d),
            onPanEnd: (_) => _dragEnd(t),
            onPanCancel: () => _dragEnd(t),
            child: CustomPaint(
              painter: TilePainter(matrix: matrix, color: color, lift: t.lift),
              child: Transform(
                transform: matrix,
                alignment: Alignment.center,
                child: Center(
                  child: _letter(
                    t.letter,
                    size * .66,
                    Tokens.onColor(color),
                    jump: t.slot,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// La letra ya va a la medida de su ficha: no crece con el texto del sistema.
  Widget _letter(String letter, double size, Color color, {Object? jump}) =>
      MediaQuery.withNoTextScaling(
        child: Letras3d(
          jugada: jump ?? false,
          child: LetterText(
            letter,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.bold,
              height: 1.2,
              color: color,
            ),
          ),
        ),
      );

  Widget _board() {
    final l = _layout;
    final matrix = solidMatrix(_kBoardTilt, _boardTurn);
    return Positioned.fromRect(
      key: const ValueKey('board'),
      rect: l.board,
      child: Semantics(
        label:
            'Pizarra: ${[
              for (final s in _slots) s?.letter ?? 'casilla vacía',
            ].join(', ')}',
        excludeSemantics: true,
        child: CustomPaint(
          key: _boardKey,
          painter: BoardPainter(matrix: matrix),
          child: Transform(
            transform: matrix,
            alignment: Alignment.center,
            child: Stack(
              children: [
                for (var i = 0; i < _slots.length; i++)
                  Positioned.fromRect(
                    rect: Rect.fromCenter(
                      center: l.slotOnBoard(i),
                      width: l.slot,
                      height: l.slot,
                    ),
                    child: CustomPaint(
                      key: Key('slot-$i'),
                      // Con su ficha puesta ya no hace falta la casilla.
                      painter: _slots[i] == null
                          ? ChalkSlotPainter(active: _over == i)
                          : null,
                      child: _hints.contains(i) && _slots[i] == null
                          ? Center(child: _ghost(_letters[i], l.slot * .66))
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Letra escrita con tiza en la casilla.
  Widget _ghost(String letter, double size) => MediaQuery.withNoTextScaling(
    child: LetterText(
      letter,
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.bold,
        height: 1.2,
        color: Tokens.white.withValues(alpha: .5),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final layout = _Layout(c.biggest, _letters.length, _tiles.length);
      _layout = layout;
      for (final (i, t) in _tiles.indexed) {
        // Al empezar y al girar el teléfono, cada una a su sitio.
        if (t.at == null || _laidOut != c.biggest) t.at = _targetOf(i);
      }
      _laidOut = c.biggest;
      return ListenableBuilder(
        listenable: _frame,
        builder: (context, _) {
          final order = [for (var i = 0; i < _tiles.length; i++) i]
            ..sort((a, b) => _tiles[a].lift.compareTo(_tiles[b].lift));
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: RoomPainter(tableTop: layout.tableTop),
                ),
              ),
              Positioned.fromRect(
                rect: layout.picture,
                child: WordImageButton(
                  book: widget.book,
                  word: widget.word,
                  size: layout.picture.width,
                  onTap: _sayWord,
                ),
              ),
              _board(),
              for (final i in order) _tileView(i),
            ],
          );
        },
      );
    },
  );

  Size? _laidOut;
}

/// Dónde va cada cosa según el espacio que haya.
@immutable
class _Layout {
  factory _Layout(Size size, int slots, int tiles) {
    final wide = size.width > size.height * 1.1;
    const gap = Tokens.s12;
    // El dibujo va encima de la pizarra o, en horizontal, a su izquierda.
    final top = wide ? size.height * .54 : size.height * .62;
    final pictureSide = wide
        ? min<double>(top - gap * 2, size.width * .28)
        : (top * .42).clamp(80.0, 210.0);
    final boardWidth = min<double>(
      size.width - gap * 2 - (wide ? pictureSide + gap * 2 : 0),
      620,
    );
    final boardHeight = wide
        ? min<double>(top - gap * 2, 260)
        : min<double>(top - pictureSide - gap * 3, 270);
    final double left;
    final double boardTop;
    final Offset picture;
    if (wide) {
      final used = pictureSide + gap * 2 + boardWidth;
      final start = (size.width - used) / 2;
      picture = Offset(start, (top - pictureSide) / 2);
      left = start + pictureSide + gap * 2;
      boardTop = (top - boardHeight) / 2;
    } else {
      final free = (top - pictureSide - boardHeight) / 3;
      picture = Offset((size.width - pictureSide) / 2, free);
      left = (size.width - boardWidth) / 2;
      boardTop = free * 2 + pictureSide;
    }
    const inner = BoardPainter.frame + Tokens.s8;
    const slotGap = Tokens.s6;
    final slot = min<double>(
      min<double>(96, boardHeight - inner * 2 - Tokens.s8),
      (boardWidth - inner * 2 - slotGap * (slots - 1)) / slots,
    );

    // Las fichas, tan grandes como quepan en una, dos o tres filas.
    final biggest = size.shortestSide > 600 ? 130.0 : 92.0;
    final trayHeight = size.height - top - gap;
    var tile = 0.0;
    var rows = 1;
    for (var r = 1; r <= 3; r++) {
      final perRow = (tiles / r).ceil();
      final t = min<double>(
        min<double>(biggest, trayHeight / r / 1.28),
        (size.width - gap * 2) / perRow / 1.18,
      );
      if (t > tile + 1) {
        tile = t;
        rows = r;
      }
    }
    final perRow = (tiles / rows).ceil();
    final homes = [
      for (var i = 0; i < tiles; i++)
        () {
          final row = i ~/ perRow;
          final inRow = min(perRow, tiles - row * perRow);
          return Offset(
            size.width / 2 + (i % perRow - (inRow - 1) / 2) * tile * 1.18,
            top +
                gap / 2 +
                trayHeight / 2 +
                (row - (rows - 1) / 2) * tile * 1.26,
          );
        }(),
    ];
    return _Layout._(
      size: size,
      tableTop: top,
      picture: picture & Size.square(pictureSide),
      board: Rect.fromLTWH(left, boardTop, boardWidth, boardHeight),
      slot: slot,
      tile: tile,
      homes: homes,
      slots: slots,
    );
  }

  const _Layout._({
    required this.size,
    required this.tableTop,
    required this.picture,
    required this.board,
    required this.slot,
    required this.tile,
    required this.homes,
    required this.slots,
  });

  final Size size;
  final double tableTop;
  final Rect picture;
  final Rect board;

  /// Lado de una casilla y de una ficha en la mesa.
  final double slot;
  final double tile;
  final List<Offset> homes;
  final int slots;

  /// Centro de la casilla [i] sobre la pizarra vista de frente.
  Offset slotOnBoard(int i) => Offset(
    board.width / 2 + (i - (slots - 1) / 2) * (slot + Tokens.s6),
    board.height / 2 - 3,
  );

  /// El mismo centro en pantalla, con la pizarra inclinada y girada [turn].
  Offset slotCenter(int i, double turn) =>
      board.center +
      MatrixUtils.transformPoint(
        solidMatrix(_kBoardTilt, turn),
        slotOnBoard(i) - board.size.center(Offset.zero),
      );
}
