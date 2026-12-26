import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/features/create/create_shell.dart';
import 'package:silabilandia/features/create/drawing.dart';
import 'package:silabilandia/features/create/paint_pictures.dart';

/// Colorear: se elige un color y se tocan las partes de la figura.
class PaintScreen extends ConsumerStatefulWidget {
  const PaintScreen({this.work, super.key});

  final PaintWork? work;

  @override
  ConsumerState<PaintScreen> createState() => _PaintScreenState();
}

class _PaintScreenState extends ConsumerState<PaintScreen>
    with SavesWork<PaintScreen> {
  late int _picture = (widget.work?.picture ?? 0).clamp(
    0,
    kPaintPictures.length - 1,
  );
  late List<int?> _colors = _blank(_picture)
    ..setAll(0, (widget.work?.colors ?? const []).take(_parts.length));
  final List<List<int?>> _past = [];
  int _color = 0;

  List<PaintPart> get _parts => kPaintPictures[_picture].parts;

  static List<int?> _blank(int picture) =>
      List.filled(kPaintPictures[picture].parts.length, null);

  @override
  void initState() {
    super.initState();
    openedWork(widget.work);
  }

  @override
  Work makeWork(int id) =>
      PaintWork(id: id, picture: _picture, colors: _colors);

  void _paint(int part) => setState(() {
    _past.add([..._colors]);
    _colors[part] = _color;
    dirty = true;
  });

  void _tap(Offset at, Size size) {
    final side = size.shortestSide;
    final origin = Offset((size.width - side) / 2, (size.height - side) / 2);
    final part = kPaintPictures[_picture].partAt((at - origin) * (100 / side));
    if (part != null) _paint(part);
  }

  /// Cambiar de figura empieza otra obra; lo pintado se guarda antes.
  Future<void> _choose(int picture) async {
    if (picture == _picture) return;
    if (dirty) {
      await saveWork();
      if (!mounted || dirty) return;
    }
    openedWork(null);
    setState(() {
      _picture = picture;
      _colors = _blank(picture);
      _past.clear();
    });
  }

  @override
  Widget build(BuildContext context) => CreateShell(
    onBack: () => unawaited(leaveWork()),
    onSave: dirty ? () => unawaited(saveWork()) : null,
    onUndo: _past.isEmpty
        ? null
        : () => setState(() {
            _colors = _past.removeLast();
            dirty = true;
          }),
    onClear: _colors.every((c) => c == null)
        ? null
        : () => setState(() {
            _past.add(_colors);
            _colors = _blank(_picture);
            dirty = true;
          }),
    canvas: ColoredBox(
      color: Tokens.lookSkyBottom,
      child: Padding(
        padding: const EdgeInsets.all(Tokens.s16),
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  key: const ValueKey('figura'),
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: (d) => _tap(d.localPosition, box.biggest),
                  child: CustomPaint(
                    painter: PaintPicturePainter(
                      kPaintPictures[_picture],
                      _colors,
                    ),
                  ),
                ),
              ),
              // Una parte por botón para el lector de pantalla.
              for (final (i, part) in _parts.indexed) _spoken(i, part, box),
            ],
          ),
        ),
      ),
    ),
    tools: Column(
      children: [
        ToolRow(
          children: [
            for (final (i, p) in kPaintPictures.indexed)
              Semantics(
                button: true,
                selected: _picture == i,
                label: p.name,
                excludeSemantics: true,
                onTap: () => unawaited(_choose(i)),
                child: GestureDetector(
                  key: ValueKey('figura-$i'),
                  onTap: () => unawaited(_choose(i)),
                  child: Container(
                    width: Tokens.minTouch,
                    height: Tokens.minTouch,
                    margin: const EdgeInsets.symmetric(horizontal: Tokens.s4),
                    padding: const EdgeInsets.all(Tokens.s4),
                    decoration: BoxDecoration(
                      color: Tokens.lookSkyBottom,
                      borderRadius: BorderRadius.circular(Tokens.radiusS),
                      border: Border.all(
                        color: _picture == i ? Tokens.success : Tokens.white,
                        width: 4,
                      ),
                    ),
                    child: CustomPaint(
                      painter: PaintPicturePainter(p, [
                        for (var k = 0; k < p.parts.length; k++) k % 7,
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        ),
        ToolRow(
          children: [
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

  Widget _spoken(int i, PaintPart part, BoxConstraints box) {
    final side = box.biggest.shortestSide;
    final r = part.path.getBounds();
    final color = _colors[i];
    return Positioned(
      left: (box.maxWidth - side) / 2 + r.left * side / 100,
      top: (box.maxHeight - side) / 2 + r.top * side / 100,
      width: r.width * side / 100,
      height: r.height * side / 100,
      child: IgnorePointer(
        child: Semantics(
          button: true,
          label:
              '${part.name}, '
              '${color == null ? 'sin pintar' : kPaintNames[color]}',
          onTap: () => _paint(i),
        ),
      ),
    );
  }
}
