import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/features/games/game_widgets.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/trace_checker.dart';

const _kCanvasHeight = 210.0;
const _kMargin = 16.0;
const _kMaxFont = 150.0;
const _kMinFont = 32.0;
const _kFontStep = 2.0;
const _kLineHeight = 1.25;

/// La cursiva tiene palos más largos arriba y abajo, y rayas que se salen del
/// ancho de la palabra (en em).
const _kCursiveLineHeight = 1.7;
const _kCursiveLift = 0.1;
const _kCursiveOverhang = 0.3;

double _lineHeightOf(LetterStyle letters) =>
    letters == LetterStyle.cursive ? _kCursiveLineHeight : _kLineHeight;

/// Grosor del trazo del dedo: crece con la letra, entre 9 y 15.
double _strokeWidthFor(double fontSize) => (fontSize * 0.1).clamp(9.0, 15.0);

/// Único estilo de la frase del trazo: lo usan tanto la medición de renglones
/// como el pintado (un TextPainter no hereda el DefaultTextStyle).
TextStyle traceTextStyle(
  double size, [
  LetterStyle letters = LetterStyle.lower,
]) {
  final cursive = letters == LetterStyle.cursive;
  return TextStyle(
    fontFamily: cursive ? kCursiveFontFamily : kAppFontFamily,
    fontSize: size,
    fontWeight: cursive ? FontWeight.normal : FontWeight.bold,
    color: Tokens.tracePhrase,
    height: _lineHeightOf(letters),
  );
}

/// Parte [phrase] en renglones por palabras que caben en [maxWidth], con la
/// letra más grande (de 150 a 32) que quepa en el lienzo. A 32 una palabra más
/// ancha que [maxWidth] queda sola en su renglón.
({double fontSize, List<String> lines, TextStyle style}) layoutTracePhrase(
  String phrase,
  double maxWidth, [
  LetterStyle letters = LetterStyle.lower,
]) {
  final lineHeight = _lineHeightOf(letters);
  final overhang = letters == LetterStyle.cursive ? _kCursiveOverhang : 0;
  final words = phrase.split(' ').where((w) => w.isNotEmpty).toList();
  ({List<String> lines, bool fits}) wrap(double size) {
    final style = traceTextStyle(size, letters);
    double measure(String s) {
      final tp = TextPainter(
        text: TextSpan(text: s, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final w = tp.width + overhang * size;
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

  for (var size = _kMaxFont; size > _kMinFont; size -= _kFontStep) {
    final (:lines, :fits) = wrap(size);
    if (fits && lines.length * size * lineHeight <= _kCanvasHeight) {
      return (fontSize: size, lines: lines, style: traceTextStyle(size, letters));
    }
  }
  return (
    fontSize: _kMinFont,
    lines: wrap(_kMinFont).lines,
    style: traceTextStyle(_kMinFont, letters),
  );
}

/// Llama a [visit] con cada renglón ya medido y su esquina en un lienzo de
/// [size] (la frase va centrada). Único cálculo de posiciones: lo comparten
/// el pintado y la validación.
void _forEachLine(
  Size size,
  double fontSize,
  List<String> lines,
  LetterStyle letters,
  TextSpan Function(int line) spanOf,
  void Function(int line, TextPainter text, Offset at) visit,
) {
  final step = fontSize * _lineHeightOf(letters);
  var y = (size.height - lines.length * step) / 2;
  if (letters == LetterStyle.cursive) y -= fontSize * _kCursiveLift;
  for (var i = 0; i < lines.length; i++) {
    final tp = TextPainter(
      text: spanOf(i),
      textDirection: TextDirection.ltr,
    )..layout();
    visit(i, tp, Offset((size.width - tp.width) / 2, y));
    tp.dispose();
    y += step;
  }
}

/// Letras de [lines] con la línea que debe seguir el dedo, colocadas donde
/// las pinta [TracePainter] en un lienzo de [size].
List<TraceTarget> traceTargets(
  Size size,
  double fontSize,
  List<String> lines, [
  LetterStyle letters = LetterStyle.lower,
]) {
  final style = traceTextStyle(fontSize, letters);
  final out = <TraceTarget>[];
  _forEachLine(
    size,
    fontSize,
    lines,
    letters,
    (i) => TextSpan(text: lines[i], style: style),
    (line, tp, at) {
      final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      if (letters == LetterStyle.cursive) {
        for (final w in RegExp(r'\S+').allMatches(lines[line])) {
          final boxes = tp.getBoxesForSelection(
            TextSelection(baseOffset: w.start, extentOffset: w.end),
          );
          if (boxes.isEmpty) continue;
          out.addAll(
            TraceTarget.ofCursive(
              w[0]!,
              line: line,
              index: w.start,
              origin: at + Offset(boxes.first.left, base),
              width: boxes.last.right - boxes.first.left,
              fontSize: fontSize,
            ),
          );
        }
        return;
      }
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
/// [missing] van en ámbar: son las que faltan por copiar. [guide] es el trazo
/// que sigue: un punto verde donde empezar y una flecha hacia dónde ir.
class TracePainter extends CustomPainter {
  const TracePainter({
    required this.phrase,
    required this.strokes,
    required this.fontSize,
    required this.lines,
    this.letters = LetterStyle.lower,
    this.missing = const [],
    this.guide,
    this.rainbow = false,
  });

  final String phrase;
  final List<List<Offset>> strokes;
  final double fontSize;
  final List<String> lines;
  final LetterStyle letters;
  final List<TraceTarget> missing;
  final List<Offset>? guide;

  /// Tinta con los colores del arcoíris en vez de roja.
  final bool rainbow;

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
  TextStyle get style => traceTextStyle(fontSize, letters);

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
      letters,
      _spanOf,
      (_, text, at) => text.paint(canvas, at),
    );

    final paint = Paint()
      ..color = Tokens.danger
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidthFor(fontSize)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()..color = Tokens.danger;
    if (rainbow) {
      // El color cambia a lo largo de las letras, no de todo el lienzo.
      final wide = lines.fold(0, (m, l) => math.max(m, l.length)) * fontSize;
      paint.shader = dot.shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: kRainbow,
      ).createShader(
        Rect.fromCenter(
          center: size.center(Offset.zero),
          width: math.min(wide * 0.6, size.width),
          height: fontSize,
        ),
      );
    }
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(
          s.first,
          _strokeWidthFor(fontSize) / 2,
          dot,
        );
      } else if (s.length > 1) {
        final path = Path()..moveTo(s.first.dx, s.first.dy);
        for (final p in s.skip(1)) {
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, paint);
      }
    }
    if (guide case final guide?) _paintGuide(canvas, guide);
    canvas.restore();
  }

  void _paintGuide(Canvas canvas, List<Offset> guide) {
    final radius = (fontSize * 0.065).clamp(5.0, 9.0);
    if (guide.length > 1) {
      final path = Path()..moveTo(guide.first.dx, guide.first.dy);
      for (final p in guide.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      final metric = path.computeMetrics().first;
      final double end = math.min(math.max(fontSize * 0.32, 22), metric.length);
      final paint = Paint()
        ..color = Tokens.blueAction
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(metric.extractPath(0, end), paint);
      final tip = metric.getTangentForOffset(end)!;
      // La dirección de los últimos píxeles, para que la punta no tiemble.
      final back = metric.getTangentForOffset(
        math.max(0, end - radius * 1.5),
      )!;
      final angle = (tip.position - back.position).direction;
      Offset wing(double turn) =>
          tip.position - Offset.fromDirection(angle + turn, radius * 1.6);
      canvas.drawPath(
        Path()
          ..moveTo(wing(0.6).dx, wing(0.6).dy)
          ..lineTo(tip.position.dx, tip.position.dy)
          ..lineTo(wing(-0.6).dx, wing(-0.6).dy),
        paint,
      );
    }
    canvas
      ..drawCircle(guide.first, radius + 2, Paint()..color = Tokens.white)
      ..drawCircle(guide.first, radius, Paint()..color = Tokens.success);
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

/// Lienzo para repasar una sílaba, palabra o frase con el dedo. Una guía
/// muestra dónde empezar cada trazo. "Listo" comprueba el dibujo con
/// [checkTrace]: marca las letras que faltan y borra solo los garabatos.
class TracePad extends StatefulWidget {
  const TracePad({
    required this.phrase,
    required this.onDone,
    this.onRetry,
    this.onLetter,
    this.rainbow = false,
    this.showButtons = true,
    super.key,
  });

  final String phrase;
  final VoidCallback onDone;

  /// Se llama cuando "Listo" no da por bueno el trazo.
  final VoidCallback? onRetry;

  /// Se llama cada vez que una letra más queda hecha.
  final VoidCallback? onLetter;

  /// Ver [TracePainter.rainbow].
  final bool rainbow;

  /// En falso no se ven "Borrar" ni "Listo" (al terminar).
  final bool showButtons;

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

  /// Letras hechas hasta ahora y el trazo que sigue (se calculan al levantar
  /// el dedo).
  int _lettersDone = 0;
  List<Offset>? _guide;

  /// Hay tinta nueva desde el último "Listo" (pulsarlo sin dibujar no cuenta
  /// como intento).
  bool _drewSinceCheck = false;

  Size _canvasSize = Size.zero;

  /// Diseño de la frase, guardado por (frase, ancho): cada movimiento del
  /// dedo repinta, pero no vuelve a medir los renglones.
  ({double fontSize, List<String> lines, TextStyle style})? _layout;
  String? _layoutPhrase;
  LetterStyle? _layoutLetters;
  double? _layoutWidth;
  List<TraceTarget> _targets = const [];

  ({double fontSize, List<String> lines, TextStyle style}) _layoutFor(
    double maxWidth,
    LetterStyle letters,
  ) {
    final cached = _layout;
    if (cached != null &&
        _layoutPhrase == widget.phrase &&
        _layoutLetters == letters &&
        _layoutWidth == maxWidth) {
      return cached;
    }
    _layoutPhrase = widget.phrase;
    _layoutLetters = letters;
    _layoutWidth = maxWidth;
    final layout = _layout = layoutTracePhrase(
      letters.show(widget.phrase),
      maxWidth,
      letters,
    );
    _targets = traceTargets(
      _canvasSize,
      layout.fontSize,
      layout.lines,
      letters,
    );
    _updateGuide(_targets);
    return layout;
  }

  /// La guía va en la primera letra de [pending] a la que le falte un trazo.
  void _updateGuide(List<TraceTarget> pending) {
    _guide = null;
    for (final t in pending) {
      _guide = nextGuideStroke(t, _strokes, _layout!.fontSize);
      if (_guide != null) return;
    }
  }

  TraceResult _checkStrokes() => checkTrace(
    targets: _targets,
    strokes: _strokes,
    fontSize: _layout!.fontSize,
    help: _retries,
  );

  void _down(PointerDownEvent e) {
    if (_pointer != null || _finished) return;
    _pointer = e.pointer;
    _drewSinceCheck = true;
    setState(() => _strokes.add([e.localPosition]));
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer || _strokes.isEmpty) return;
    setState(() => _strokes.last.add(e.localPosition));
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    final pending = _checkStrokes().missing;
    setState(() => _updateGuide(pending));
    final done = _targets.length - pending.length;
    if (done > _lettersDone) widget.onLetter?.call();
    _lettersDone = done;
  }

  void _clear() {
    if (_finished) return;
    setState(() {
      _strokes.clear();
      _missing = const [];
      _pointer = null;
      _lettersDone = 0;
      _updateGuide(_targets);
    });
  }

  void _check() {
    if (_finished) return;
    final result = _checkStrokes();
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
      if (result.kept.length < _strokes.length) {
        _strokes
          ..clear()
          ..addAll(List.of(result.kept));
        _pointer = null;
      }
      _missing = result.missing;
      _lettersDone = _targets.length - _missing.length;
      _updateGuide(_missing);
    });
    widget.onRetry?.call();
  }

  void _finish() {
    if (_finished) return;
    setState(() {
      _finished = true;
      _guide = null;
      _missing = const [];
    });
    final box = _okKey.currentContext;
    if (box != null) burstConfetti(box);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final letters = LetterStyleScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Tokens.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Repasa con el dedo ✏️',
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
              final layout = _layoutFor(
                constraints.maxWidth - 2 * _kMargin,
                letters,
              );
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
                      letters: letters,
                      strokes: List.of(_strokes),
                      fontSize: layout.fontSize,
                      lines: layout.lines,
                      missing: _missing,
                      guide: _guide,
                      rainbow: widget.rainbow,
                    ),
                    foregroundPainter: const _DashedBorderPainter(),
                  ),
                ),
              );
              return Semantics(
                container: true,
                label: 'Lienzo para repasar con el dedo: ${widget.phrase}',
                child: canvas,
              );
            },
          ),
          const SizedBox(height: Tokens.s16),
          if (widget.showButtons) Wrap(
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
