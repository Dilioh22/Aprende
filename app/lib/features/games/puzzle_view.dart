import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/games/game_activity.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/features/games/jigsaw.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/math/math_views.dart';

/// Rompecabezas: las piezas se arrastran de la bandeja a su hueco. Soltarla
/// en otro lado no es un fallo: la pieza vuelve a la bandeja.
class PuzzleView extends StatefulWidget {
  const PuzzleView({required this.activity, required this.ctx, super.key});

  final PuzzleGame activity;
  final LessonContext ctx;

  @override
  State<PuzzleView> createState() => PuzzleViewState();
}

@visibleForTesting
class PuzzleViewState extends State<PuzzleView>
    with SolvableMixin<PuzzleView>, AskOnStart<PuzzleView> {
  late final PuzzleGame _a = widget.activity;
  late final JigsawCut _cut = JigsawCut(_a.columns, _a.rows, _a.seed);
  final Set<int> _placed = {};
  ui.Image? _image;
  bool _missing = false;
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener(
    _gotImage,
    onError: (_, _) {
      if (mounted) setState(() => _missing = true);
    },
  );

  /// Pieza en la mano y dónde va su centro.
  int? _held;
  Offset _at = Offset.zero;

  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => kPutTogether;

  @visibleForTesting
  Set<int> get placed => _placed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream != null) return;
    _stream = AssetImage(
      _a.picture.asset,
    ).resolve(createLocalImageConfiguration(context))..addListener(_listener);
  }

  /// Del clip solo se usa el primer cuadro: el dibujo se mueve al terminar.
  void _gotImage(ImageInfo info, bool _) {
    if (_image == null && mounted) {
      setState(() => _image = info.image.clone());
    }
    info.dispose();
    scheduleMicrotask(() => _stream?.removeListener(_listener));
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _image?.dispose();
    super.dispose();
  }

  void _place(int i) {
    if (solved || _placed.contains(i)) return;
    setState(() {
      _held = null;
      _placed.add(i);
    });
    ctx.hit();
    if (_placed.length < _a.columns * _a.rows) return;
    ctx.say(_a.picture.word);
    burstConfetti(context);
    solve(ctx.onDone, delay: const Duration(milliseconds: 2600));
  }

  void _drop(int i, _Layout l) {
    if (_held != i) return;
    if ((_at - l.home(i)).distance < l.cell.longestSide * .55) {
      _place(i);
    } else {
      setState(() => _held = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_missing) {
      // Sin el dibujo no hay qué armar: se sigue con lo demás.
      return Center(
        child: IconButton(
          iconSize: Tokens.minTouch,
          onPressed: ctx.onDone,
          tooltip: 'Siguiente',
          icon: const Icon(Icons.arrow_forward_rounded),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final l = _Layout(box.biggest, _a);
        final waiting = [
          for (final i in _a.order)
            if (!_placed.contains(i) && i != _held) i,
        ];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fromRect(
              rect: l.board,
              child: CustomPaint(
                painter: JigsawBoardPainter(
                  cut: _cut,
                  cell: l.cell,
                  image: _image,
                  ghost: _a.ghost,
                ),
              ),
            ),
            for (final i in _placed) _piece(i, l),
            for (final i in waiting) _piece(i, l),
            if (_held case final i?) _piece(i, l),
            if (solved)
              Positioned.fromRect(
                rect: l.board.deflate(JigsawBoardPainter.frame),
                // El dibujo completo cobra vida.
                child: Semantics(
                  label: _a.picture.word,
                  excludeSemantics: true,
                  child: Image.asset(_a.picture.asset, fit: BoxFit.fill),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _piece(int i, _Layout l) {
    final placed = _placed.contains(i);
    final held = _held == i;
    final full = PiecePainter.fullSize(l.cell);
    final slot = l.slot(_a.order.indexOf(i));
    final scale = placed || held ? 1.0 : l.trayScale;
    final center = placed
        ? l.home(i)
        : held
        ? _at
        : slot;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedPositioned.fromRect(
      key: ValueKey('piece-$i'),
      duration: held || reduce
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      rect: Rect.fromCenter(
        center: center,
        width: full.width * scale,
        height: full.height * scale,
      ),
      child: IgnorePointer(
        ignoring: placed || solved,
        child: Semantics(
          button: !placed,
          label: placed
              ? null
              : 'Pieza ${i + 1} de ${_a.columns * _a.rows}. Toca para ponerla',
          onTap: placed ? null : () => _place(i),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onPanDown: (d) {
              if (_held != null) return;
              setState(() {
                _held = i;
                _at = center;
              });
            },
            onPanUpdate: (d) {
              if (_held == i) setState(() => _at += d.delta);
            },
            onPanEnd: (_) => _drop(i, l),
            onPanCancel: () => _drop(i, l),
            child: CustomPaint(
              painter: PiecePainter(
                cut: _cut,
                index: i,
                cell: l.cell,
                image: _image,
                color: Tokens.rimAmber,
                lifted: held,
                placed: placed,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dónde va cada cosa: el tablero y la bandeja, abajo o al lado.
class _Layout {
  factory _Layout(Size area, PuzzleGame a) {
    const pad = Tokens.s8;
    final wide = area.width > area.height * 1.2;
    final side = wide
        ? min(area.height - 2 * pad - 8, area.width * .5)
        : min(area.width - 2 * pad, area.height * .6);
    final board = wide
        ? Rect.fromLTWH(pad, (area.height - side) / 2, side, side)
        : Rect.fromLTWH((area.width - side) / 2, pad, side, side);
    final tray = wide
        ? Rect.fromLTRB(
            board.right + pad,
            pad,
            area.width - pad,
            area.height - pad,
          )
        : Rect.fromLTRB(
            pad,
            board.bottom + pad + 6,
            area.width - pad,
            area.height - pad,
          );
    const frame = JigsawBoardPainter.frame * 2;
    final cell = Size(
      (side - frame) / a.columns,
      (side - frame) / a.rows,
    );
    final full = PiecePainter.fullSize(cell);
    final n = a.columns * a.rows;
    var best = (scale: 0.0, columns: 1);
    for (var columns = 1; columns <= n; columns++) {
      final rows = (n / columns).ceil();
      final scale = min(
        tray.width / columns / full.width,
        tray.height / rows / full.height,
      );
      if (scale > best.scale) best = (scale: scale, columns: columns);
    }
    return _Layout._(
      board,
      tray,
      cell,
      a,
      min(1, best.scale),
      best.columns,
    );
  }

  const _Layout._(
    this.board,
    this.tray,
    this.cell,
    this._a,
    this.trayScale,
    this._columns,
  );

  final Rect board;
  final Rect tray;
  final Size cell;
  final PuzzleGame _a;
  final double trayScale;
  final int _columns;

  /// Centro del hueco de la pieza [i].
  Offset home(int i) =>
      board.topLeft +
      const Offset(JigsawBoardPainter.frame, JigsawBoardPainter.frame) +
      Offset(
        (i % _a.columns + .5) * cell.width,
        (i ~/ _a.columns + .5) * cell.height,
      );

  /// Centro del lugar [n] de la bandeja.
  Offset slot(int n) {
    final rows = (_a.order.length / _columns).ceil();
    return tray.topLeft +
        Offset(
          (n % _columns + .5) * tray.width / _columns,
          (n ~/ _columns + .5) * tray.height / rows,
        );
  }
}
