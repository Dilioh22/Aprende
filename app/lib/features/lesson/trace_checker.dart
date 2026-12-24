import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:silabilandia/features/lesson/trace_cursive.dart';
import 'package:silabilandia/features/lesson/trace_glyphs.dart';

// Valores calibrados con todo lo que se traza en el libro (ver
// `trace_checker_test.dart`): aceptan copias torcidas y temblorosas y rechazan
// rayas, zigzags y espirales sobre el texto.

/// Tolerancia al trazar, en em: cuánto puede separarse el dedo de la línea.
const _kTolerance = 0.17;

/// Con letra pequeña el dedo no es más preciso: tolerancia mínima en píxeles.
const _kMinTolerance = 6.5;

/// Con letra grande el pulso tampoco empeora: tolerancia máxima en píxeles.
const _kMaxTolerance = 17.0;

/// Diferencia máxima de dirección entre el dedo y la letra (45°). Evita que
/// una raya horizontal "pinte" los palos verticales que cruza.
final double _kMinAlignment = math.cos(math.pi / 4);

/// Parte de una letra que hay que recorrer para darla por hecha.
const _kGlyphCoverage = 0.75;

/// Parte de las letras de la frase que deben estar hechas.
const _kDoneGlyphs = 0.8;

/// Más tinta que esto (en veces el largo de las letras) es un garabato.
const _kMaxInk = 2.4;

/// Parte de la tinta que debe seguir alguna letra (cerca y en su dirección).
const _kUsefulInk = 0.8;

/// Separación con que se remuestrea el trazo del dedo, en píxeles.
const _kInkStep = 3.0;

/// Una letra de la frase colocada en el lienzo.
@immutable
class TraceTarget {
  const TraceTarget({
    required this.line,
    required this.index,
    required this.strokes,
    this.guide = const [],
  });

  /// Coloca la línea central de [char] con el origen en [origin] (sobre la
  /// línea base) y ancho [width]. Null si no hay que trazarla (espacio, punto).
  static TraceTarget? of(
    String char, {
    required int line,
    required int index,
    required Offset origin,
    required double width,
    required double fontSize,
  }) {
    final glyph = traceGlyphs[char];
    if (glyph == null) return null;
    final sx = width / glyph.advance;
    final sy = fontSize / 1000;
    List<List<Offset>> place(List<List<int>> paths) => [
      for (final s in paths)
        [
          for (var i = 0; i < s.length; i += 2)
            origin + Offset(s[i] * sx, s[i + 1] * sy),
        ],
    ];
    return TraceTarget(
      line: line,
      index: index,
      strokes: place(glyph.strokes),
      guide: place(glyph.guide),
    );
  }

  /// Las letras de [word] en cursiva, con el origen de la palabra en [origin] y
  /// ancho [width]. [index] es la posición de su primera letra en el renglón.
  /// Vacía si la palabra no está en `trace_cursive.dart`.
  static List<TraceTarget> ofCursive(
    String word, {
    required int line,
    required int index,
    required Offset origin,
    required double width,
    required double fontSize,
  }) {
    final shape = cursiveWords[word];
    if (shape == null) return const [];
    final sx = width / shape.advance;
    final sy = fontSize / 1000;
    List<List<Offset>> place(int left, List<List<int>> paths) => [
      for (final s in paths)
        [
          for (var i = 0; i < s.length; i += 2)
            origin + Offset((left + s[i]) * sx, s[i + 1] * sy),
        ],
    ];
    return [
      for (final (i, (letter, left)) in shape.letters.indexed)
        TraceTarget(
          line: line,
          index: index + i,
          strokes: place(left, cursiveLetters[letter].strokes),
          guide: place(left, cursiveLetters[letter].guide),
        ),
    ];
  }

  /// Renglón y posición de la letra dentro de él.
  final int line;
  final int index;

  /// Línea central de la letra, en coordenadas del lienzo.
  final List<List<Offset>> strokes;

  /// Los mismos trazos en el orden y sentido en que se escriben.
  final List<List<Offset>> guide;
}

enum TraceVerdict {
  /// La frase está bien copiada.
  ok,

  /// Faltan letras; lo dibujado sirve.
  missing,

  /// Es un garabato: nada de lo dibujado sirve.
  scribble,
}

@immutable
class TraceResult {
  const TraceResult(this.verdict, this.missing, this.kept);

  final TraceVerdict verdict;

  /// Letras que aún no están hechas.
  final List<TraceTarget> missing;

  /// Trazos del dedo que sirven; los demás conviene borrarlos.
  final List<List<Offset>> kept;
}

typedef _Sample = ({Offset at, Offset? dir});

/// Puntos de [stroke] cada [step] píxeles con su dirección (null si es un
/// punto suelto).
List<_Sample> _sample(List<Offset> stroke, double step) {
  final points = [stroke.first];
  for (final p in stroke.skip(1)) {
    var from = points.last;
    var left = (p - from).distance;
    while (left >= step) {
      from += (p - from) * (step / left);
      points.add(from);
      left = (p - from).distance;
    }
  }
  if (points.length == 1) return [(at: points.first, dir: null)];
  return [
    for (var i = 0; i < points.length; i++)
      (
        at: points[i],
        dir: _unit(
          points[math.min(i + 1, points.length - 1)] -
              points[math.max(i - 1, 0)],
        ),
      ),
  ];
}

Offset? _unit(Offset v) => v.distance < 0.01 ? null : v / v.distance;

double _lengthOf(List<Offset> s) {
  var total = 0.0;
  for (var i = 1; i < s.length; i++) {
    total += (s[i] - s[i - 1]).distance;
  }
  return total;
}

double _toleranceFor(double fontSize) =>
    (fontSize * _kTolerance).clamp(_kMinTolerance, _kMaxTolerance);

List<_Sample> _inkOf(List<List<Offset>> strokes) => [
  for (final s in strokes)
    if (s.isNotEmpty) ..._sample(s, _kInkStep),
];

/// Cuántos puntos de [stroke] cubre la tinta y cuántos tiene. Anota en
/// [useful] qué tinta sigue el trazo.
({int covered, int total}) _cover(
  List<Offset> stroke,
  List<_Sample> ink,
  double tolerance, [
  List<bool>? useful,
]) {
  final near = tolerance * tolerance;
  final samples = _sample(stroke, _kInkStep);
  var covered = 0;
  for (final (:at, :dir) in samples) {
    var hit = false;
    for (var i = 0; i < ink.length; i++) {
      if ((ink[i].at - at).distanceSquared > near) continue;
      final d = ink[i].dir;
      // Un punto de la letra vale con cualquier toque; un toque suelto no
      // vale como línea.
      if (dir == null ||
          (d != null &&
              (d.dx * dir.dx + d.dy * dir.dy).abs() >= _kMinAlignment)) {
        hit = true;
        useful?[i] = true;
      }
    }
    if (hit) covered++;
  }
  return (covered: covered, total: samples.length);
}

/// Siguiente trazo de [target] que falta por hacer, para mostrar dónde
/// empezar. Null si ya están todos.
List<Offset>? nextGuideStroke(
  TraceTarget target,
  List<List<Offset>> strokes,
  double fontSize,
) {
  final ink = _inkOf(strokes);
  final tolerance = _toleranceFor(fontSize);
  for (final g in target.guide) {
    final (:covered, :total) = _cover(g, ink, tolerance);
    if (covered < total * _kGlyphCoverage) return g;
  }
  return null;
}

/// Comprueba si [strokes] copia las letras [targets]. No importa el orden, el
/// sentido ni cuántas veces se levante el dedo.
///
/// Si sobra tinta fuera de las letras, descarta los trazos que no siguen
/// ninguna y juzga el resto: un resbalón no estropea lo bien hecho.
///
/// [help] son los intentos fallidos anteriores: cada uno (hasta 2) amplía la
/// tolerancia, para que nadie se quede atascado.
TraceResult checkTrace({
  required List<TraceTarget> targets,
  required List<List<Offset>> strokes,
  required double fontSize,
  int help = 0,
}) {
  if (targets.isEmpty) return TraceResult(TraceVerdict.ok, const [], strokes);
  final tolerance = _toleranceFor(fontSize) * (1 + 0.15 * help.clamp(0, 2));

  final ink = _inkOf(strokes);
  final useful = List.filled(ink.length, false);
  final missing = <TraceTarget>[];
  var wanted = 0.0;
  for (final t in targets) {
    var covered = 0;
    var total = 0;
    for (final s in t.strokes) {
      wanted += _lengthOf(s);
      final c = _cover(s, ink, tolerance, useful);
      covered += c.covered;
      total += c.total;
    }
    if (covered < total * _kGlyphCoverage) missing.add(t);
  }

  if (ink.length * _kInkStep > wanted * _kMaxInk) {
    return TraceResult(TraceVerdict.scribble, targets, const []);
  }
  if (_share(useful) < _kUsefulInk) {
    final kept = <List<Offset>>[];
    var at = 0;
    for (final s in strokes) {
      final n = _inkOf([s]).length;
      if (n > 0 && _share(useful.sublist(at, at + n)) >= _kUsefulInk) {
        kept.add(s);
      }
      at += n;
    }
    if (kept.isEmpty) {
      return TraceResult(TraceVerdict.scribble, targets, const []);
    }
    return checkTrace(
      targets: targets,
      strokes: kept,
      fontSize: fontSize,
      help: help,
    );
  }
  final done = targets.length - missing.length;
  return TraceResult(
    done >= targets.length * _kDoneGlyphs
        ? TraceVerdict.ok
        : TraceVerdict.missing,
    missing,
    strokes,
  );
}

/// Parte de [flags] que es verdadera (1 si está vacía).
double _share(List<bool> flags) =>
    flags.isEmpty ? 1 : flags.where((f) => f).length / flags.length;
