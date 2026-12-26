import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/features/create/create_shell.dart';
import 'package:silabilandia/features/create/drawing.dart';

/// Dibujo libre: el dedo pinta con colores, arcoíris y tres grosores.
class DrawingScreen extends ConsumerStatefulWidget {
  const DrawingScreen({this.work, super.key});

  final DrawingWork? work;

  @override
  ConsumerState<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends ConsumerState<DrawingScreen>
    with SavesWork<DrawingScreen> {
  static const _widths = [18, 36, 64];

  late List<DrawnLine> _lines = [...?widget.work?.lines];
  final List<List<DrawnLine>> _past = [];
  int _color = DrawnLine.rainbow;
  int _width = _widths[1];
  int? _pointer;

  @override
  void initState() {
    super.initState();
    openedWork(widget.work);
  }

  @override
  Work makeWork(int id) => DrawingWork(id: id, lines: _lines);

  List<int> _at(Offset p, double width) => [
    (p.dx / width * 1000).round(),
    (p.dy / width * 1000).round(),
  ];

  void _down(PointerDownEvent e, double width) {
    if (_pointer != null) return;
    _pointer = e.pointer;
    setState(() {
      _past.add([..._lines]);
      _lines.add(DrawnLine(_color, _width, _at(e.localPosition, width)));
      dirty = true;
    });
  }

  void _move(PointerMoveEvent e, double width) {
    if (e.pointer != _pointer) return;
    final points = _lines.last.points;
    final [x, y] = _at(e.localPosition, width);
    final dx = x - points[points.length - 2];
    final dy = y - points.last;
    // Con un punto cada pocos píxeles la obra guardada pesa poco.
    if (dx * dx + dy * dy < 64) return;
    setState(() => points.addAll([x, y]));
  }

  void _up(PointerEvent e) {
    if (e.pointer == _pointer) _pointer = null;
  }

  @override
  Widget build(BuildContext context) => CreateShell(
    onBack: () => unawaited(leaveWork()),
    onSave: dirty ? () => unawaited(saveWork()) : null,
    onUndo: _past.isEmpty
        ? null
        : () => setState(() {
            _lines = _past.removeLast();
            dirty = true;
          }),
    onClear: _lines.isEmpty
        ? null
        : () => setState(() {
            _past.add(_lines);
            _lines = [];
            dirty = true;
          }),
    canvas: LayoutBuilder(
      builder: (context, box) => Semantics(
        label: 'Hoja para dibujar con el dedo',
        child: RawGestureDetector(
          gestures: {
            EagerGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                  EagerGestureRecognizer.new,
                  (_) {},
                ),
          },
          child: Listener(
            key: const ValueKey('hoja'),
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _down(e, box.maxWidth),
            onPointerMove: (e) => _move(e, box.maxWidth),
            onPointerUp: _up,
            onPointerCancel: _up,
            child: CustomPaint(
              painter: DrawingPainter(_lines),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    ),
    tools: Column(
      children: [
        ToolRow(
          children: [
            for (final (i, w) in _widths.indexed)
              Semantics(
                button: true,
                selected: _width == w,
                label: 'Línea ${const ['delgada', 'mediana', 'gruesa'][i]}',
                excludeSemantics: true,
                onTap: () => setState(() => _width = w),
                child: GestureDetector(
                  onTap: () => setState(() => _width = w),
                  child: Container(
                    width: 84,
                    height: Tokens.minTouch,
                    margin: const EdgeInsets.symmetric(horizontal: Tokens.s4),
                    decoration: BoxDecoration(
                      color: Tokens.white,
                      borderRadius: BorderRadius.circular(Tokens.radiusS),
                      border: Border.all(
                        color: _width == w ? Tokens.success : Tokens.white,
                        width: 4,
                      ),
                    ),
                    child: CustomPaint(
                      painter: DrawingPainter([
                        DrawnLine(_color, w * 4, const [220, 360, 780, 360]),
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        ),
        ToolRow(
          children: [
            PaintDot(
              label: 'arcoíris',
              selected: _color == DrawnLine.rainbow,
              onTap: () => setState(() => _color = DrawnLine.rainbow),
            ),
            for (final (i, c) in kPaints.indexed)
              PaintDot(
                key: ValueKey('color-$i'),
                color: c,
                label: kPaintNames[i],
                selected: _color == i,
                onTap: () => setState(() => _color = i),
              ),
          ],
        ),
      ],
    ),
  );
}
