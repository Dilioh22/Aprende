import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/trace_checker.dart';

const _kCanvasHeight = 210.0;
const _kMargin = 16.0;
const _kBigFont = 44.0;
const _kSmallFont = 32.0;
const _kMaxLines = 3;
const _kLineHeight = 1.25;
const _kStrokeWidth = 9.0;

/// Único estilo de la frase del trazo: lo usan tanto la medición de renglones
/// como el pintado (un TextPainter no hereda el DefaultTextStyle).
TextStyle traceTextStyle(double size) => TextStyle(
  fontFamily: kAppFontFamily,
  fontSize: size,
  fontWeight: FontWeight.bold,
  color: Tokens.tracePhrase,
  height: _kLineHeight,
);

/// Parte [phrase] en renglones por palabras que caben en [maxWidth]. Usa
/// fuente 44 y, si necesita más de 3 renglones o alguna palabra sola no cabe
/// a lo ancho, 32 (como el prototipo HTML). Una palabra más ancha que
/// [maxWidth] queda sola en su renglón.
({double fontSize, List<String> lines, TextStyle style}) layoutTracePhrase(
  String phrase,
  double maxWidth,
) {
  final words = phrase.split(' ').where((w) => w.isNotEmpty).toList();
  ({List<String> lines, bool fits}) wrap(double size) {
    final style = traceTextStyle(size);
    double measure(String s) {
      final tp = TextPainter(
        text: TextSpan(text: s, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final w = tp.width;
      tp.dispose();
      return w;
    }

    final lines = <String>[];
    var fits = true;
    var line = '';
    for (final w in words) {
      final candidate = line.isEmpty ? w : '$line $w';
      if (line.isNotEmpty && measure(candidate) > maxWidth) {
        lines.add(line);
        line = w;
      } else {
        line = candidate;
      }
    }
    if (line.isNotEmpty) lines.add(line);
    for (final l in lines) {
      if (measure(l) > maxWidth) fits = false;
    }
    return (lines: lines, fits: fits);
  }

  final big = wrap(_kBigFont);
  if (big.lines.length <= _kMaxLines && big.fits) {
    return (
      fontSize: _kBigFont,
      lines: big.lines,
      style: traceTextStyle(_kBigFont),
    );
  }
  return (
    fontSize: _kSmallFont,
    lines: wrap(_kSmallFont).lines,
    style: traceTextStyle(_kSmallFont),
  );
}

/// Llama a [visit] con cada renglón ya medido y su esquina en un lienzo de
/// [size] (la frase va centrada). Único cálculo de posiciones: lo comparten
/// el pintado y la validación.
void _forEachLine(
  Size size,
  double fontSize,
  List<String> lines,
  TextSpan Function(int line) spanOf,
  void Function(int line, TextPainter text, Offset at) visit,
) {
  var y = (size.height - lines.length * fontSize * _kLineHeight) / 2;
  for (var i = 0; i < lines.length; i++) {
    final tp = TextPainter(
      text: spanOf(i),
      textDirection: TextDirection.ltr,
    )..layout();
    visit(i, tp, Offset((size.width - tp.width) / 2, y));
    tp.dispose();
    y += fontSize * _kLineHeight;
  }
}

/// Letras de [lines] con la línea que debe seguir el dedo, colocadas donde
/// las pinta [TracePainter] en un lienzo de [size].
List<TraceTarget> traceTargets(Size size, double fontSize, List<String> lines) {
  final style = traceTextStyle(fontSize);
  final out = <TraceTarget>[];
  _forEachLine(
    size,
    fontSize,
    lines,
    (i) => TextSpan(text: lines[i], style: style),
    (line, tp, at) {
      final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      for (var i = 0; i < lines[line].length; i++) {
        final box = tp
            .getBoxesForSelection(
              TextSelection(baseOffset: i, extentOffset: i + 1),
            )
            .firstOrNull;
        if (box == null) continue;
        final target = TraceTarget.of(
          lines[line][i],
          line: line,
          index: i,
          origin: at + Offset(box.left, base),
          width: box.right - box.left,
          fontSize: fontSize,
        );
        if (target != null) out.add(target);
      }
    },
  );
  return out;
}

/// Pinta la frase en gris claro y encima los trazos del dedo. Las letras de
/// [missing] van en ámbar: son las que faltan por copiar.
class TracePainter extends CustomPainter {
  const TracePainter({
    required this.phrase,
    required this.strokes,
    required this.fontSize,
    required this.lines,
    this.missing = const [],
  });

  final String phrase;
  final List<List<Offset>> strokes;
  final double fontSize;
  final List<String> lines;
  final List<TraceTarget> missing;

  TextSpan _spanOf(int line) {
    final marked = {
      for (final t in missing)
        if (t.line == line) t.index,
    };
    final text = lines[line];
    if (marked.isEmpty) return TextSpan(text: text, style: style);
    return TextSpan(
      style: style,
      children: [
        for (var i = 0; i < text.length; i++)
          TextSpan(
            text: text[i],
            style: marked.contains(i)
                ? const TextStyle(color: Tokens.accent)
                : null,
          ),
      ],
    );
  }

  /// Estilo con que se pinta (el mismo con que se midieron los renglones).
  TextStyle get style => traceTextStyle(fontSize);

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(20),
    );
    canvas
      ..save()
      ..clipRRect(box)
      ..drawRRect(box, Paint()..color = Tokens.white);

    _forEachLine(
      size,
      fontSize,
      lines,
      _spanOf,
      (_, text, at) => text.paint(canvas, at),
    );

    final paint = Paint()
      ..color = Tokens.danger
      ..style = PaintingStyle.stroke
      ..strokeWidth = _kStrokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(
          s.first,
          _kStrokeWidth / 2,
          Paint()..color = Tokens.danger,
        );
      } else if (s.length > 1) {
        final path = Path()..moveTo(s.first.dx, s.first.dy);
        for (final p in s.skip(1)) {
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(TracePainter old) => true;
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(20)));
    final paint = Paint()
      ..color = Tokens.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    const dash = 12.0;
    const gap = 8.0;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + dash, metric.length)),
          paint,
        );
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => false;
}

/// Intentos fallidos (cada uno con algo nuevo dibujado) tras los que se deja
/// seguir igualmente, para que ningún niño se quede atascado.
const kMaxTraceRetries = 3;

/// Lienzo para copiar la frase con el dedo. "Listo" comprueba el trazo con
/// [checkTrace]: si faltan letras las marca y conserva lo dibujado; si es un
/// garabato, lo borra.
class TracePad extends StatefulWidget {
  const TracePad({
    required this.phrase,
    required this.onDone,
    this.onRetry,
    super.key,
  });

  final String phrase;
  final VoidCallback onDone;

  /// Se llama cuando "Listo" no da por bueno el trazo.
  final VoidCallback? onRetry;

  @override
  State<TracePad> createState() => _TracePadState();
}

class _TracePadState extends State<TracePad> {
  final List<List<Offset>> _strokes = [];
  final GlobalKey _okKey = GlobalKey();
  int? _pointer;
  bool _finished = false;
  List<TraceTarget> _missing = const [];
  int _retries = 0;

  /// Hay tinta nueva desde el último "Listo" (pulsarlo sin dibujar no cuenta
  /// como intento).
  bool _drewSinceCheck = false;

  Size _canvasSize = Size.zero;

  /// Diseño de la frase, guardado por (frase, ancho): cada movimiento del
  /// dedo repinta, pero no vuelve a medir los renglones.
  ({double fontSize, List<String> lines, TextStyle style})? _layout;
  String? _layoutPhrase;
  double? _layoutWidth;

  ({double fontSize, List<String> lines, TextStyle style}) _layoutFor(
    double maxWidth,
  ) {
    final cached = _layout;
    if (cached != null &&
        _layoutPhrase == widget.phrase &&
        _layoutWidth == maxWidth) {
      return cached;
    }
    _layoutPhrase = widget.phrase;
    _layoutWidth = maxWidth;
    return _layout = layoutTracePhrase(widget.phrase, maxWidth);
  }

  void _down(PointerDownEvent e) {
    if (_pointer != null) return;
    _pointer = e.pointer;
    _drewSinceCheck = true;
    setState(() => _strokes.add([e.localPosition]));
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer || _strokes.isEmpty) return;
    setState(() => _strokes.last.add(e.localPosition));
  }

  void _up(PointerEvent e) {
    if (e.pointer == _pointer) _pointer = null;
  }

  void _clear() => setState(() {
    _strokes.clear();
    _missing = const [];
    _pointer = null;
  });

  void _check() {
    if (_finished) return;
    final layout = _layoutFor(_canvasSize.width - 2 * _kMargin);
    final result = checkTrace(
      targets: traceTargets(_canvasSize, layout.fontSize, layout.lines),
      strokes: _strokes,
      fontSize: layout.fontSize,
      help: _retries,
    );
    // Con lector de pantalla no se puede calcar: el trazo no se exige.
    if (result.verdict == TraceVerdict.ok ||
        MediaQuery.accessibleNavigationOf(context)) {
      _finish();
      return;
    }
    if (_drewSinceCheck) _retries++;
    if (_retries >= kMaxTraceRetries) {
      _finish();
      return;
    }
    _drewSinceCheck = false;
    setState(() {
      if (result.verdict == TraceVerdict.scribble) {
        _strokes.clear();
        _pointer = null;
      }
      _missing = result.missing;
    });
    widget.onRetry?.call();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    final box = _okKey.currentContext;
    if (box != null) burstConfetti(box);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Tokens.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Copia esta frase con el dedo ✏️',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: Tokens.fontSmall,
              fontWeight: FontWeight.bold,
              color: Tokens.ink,
            ),
          ),
          const SizedBox(height: Tokens.s8),
          LayoutBuilder(
            builder: (context, constraints) {
              _canvasSize = Size(constraints.maxWidth, _kCanvasHeight);
              final layout = _layoutFor(constraints.maxWidth - 2 * _kMargin);
              final canvas = RawGestureDetector(
                // Gana la arena al instante: arrastrar dibuja y no desplaza
                // el scroll que envuelve la actividad.
                gestures: {
                  EagerGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        EagerGestureRecognizer
                      >(EagerGestureRecognizer.new, (_) {}),
                },
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _down,
                  onPointerMove: _move,
                  onPointerUp: _up,
                  onPointerCancel: _up,
                  child: CustomPaint(
                    key: const Key('trace-canvas'),
                    size: const Size(double.infinity, _kCanvasHeight),
                    painter: TracePainter(
                      phrase: widget.phrase,
                      strokes: List.of(_strokes),
                      fontSize: layout.fontSize,
                      lines: layout.lines,
                      missing: _missing,
                    ),
                    foregroundPainter: const _DashedBorderPainter(),
                  ),
                ),
              );
              return Semantics(
                container: true,
                label: 'Lienzo para copiar la frase: ${widget.phrase}',
                child: canvas,
              );
            },
          ),
          const SizedBox(height: Tokens.s16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Tokens.s16,
            runSpacing: Tokens.s16,
            children: [
              OptionButton(
                label: '🧽',
                semanticLabel: 'Borrar',
                color: Tokens.optionColors[2],
                fontSize: Tokens.fontTitle,
                onTap: _clear,
              ),
              KeyedSubtree(
                key: _okKey,
                child: OptionButton(
                  label: '✔ Listo',
                  color: Tokens.optionColors[3],
                  fontSize: Tokens.fontTitle,
                  onTap: _check,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
