import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:silabilandia/features/lesson/trace_glyphs.dart';

// Valores calibrados con todas las frases del libro (ver
// `trace_checker_test.dart`): aceptan copias torcidas y temblorosas y rechazan
// rayas, zigzags y espirales sobre el texto.

/// Tolerancia al trazar, en em: cuánto puede separarse el dedo de la línea.
const _kTolerance = 0.17;

/// Con letra pequeña el dedo no es más preciso: tolerancia mínima en píxeles.
const _kMinTolerance = 6.5;

/// Diferencia máxima de dirección entre el dedo y la letra (45°). Evita que
/// una raya horizontal "pinte" los palos verticales que cruza.
final double _kMinAlignment = math.cos(math.pi / 4);

/// Parte de una letra que hay que recorrer para darla por hecha.
const _kGlyphCoverage = 0.6;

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
    return TraceTarget(
      line: line,
      index: index,
      strokes: [
        for (final s in glyph.strokes)
          [
            for (var i = 0; i < s.length; i += 2)
              origin + Offset(s[i] * sx, s[i + 1] * sy),
          ],
      ],
    );
  }

  /// Renglón y posición de la letra dentro de él.
  final int line;
  final int index;

  /// Línea central de la letra, en coordenadas del lienzo.
  final List<List<Offset>> strokes;
}

enum TraceVerdict {
  /// La frase está bien copiada.
  ok,

  /// Faltan letras; lo dibujado sirve.
  missing,

  /// Es un garabato: conviene empezar de nuevo.
  scribble,
}

@immutable
class TraceResult {
  const TraceResult(this.verdict, this.missing);

  final TraceVerdict verdict;

  /// Letras que aún no están hechas.
  final List<TraceTarget> missing;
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

/// Comprueba si [strokes] copia las letras [targets]. No importa el orden, el
/// sentido ni cuántas veces se levante el dedo.
///
/// [help] son los intentos fallidos anteriores: cada uno (hasta 2) amplía la
/// tolerancia, para que nadie se quede atascado.
TraceResult checkTrace({
  required List<TraceTarget> targets,
  required List<List<Offset>> strokes,
  required double fontSize,
  int help = 0,
}) {
  if (targets.isEmpty) return const TraceResult(TraceVerdict.ok, []);
  final boost = 1 + 0.15 * help.clamp(0, 2);
  final tolerance = math.max(fontSize * _kTolerance, _kMinTolerance) * boost;
  final near = tolerance * tolerance;

  final ink = [
    for (final s in strokes)
      if (s.isNotEmpty) ..._sample(s, _kInkStep),
  ];
  final useful = List.filled(ink.length, false);

  final missing = <TraceTarget>[];
  var wanted = 0.0;
  for (final t in targets) {
    var covered = 0;
    var total = 0;
    for (final s in t.strokes) {
      wanted += _lengthOf(s);
      for (final (:at, :dir) in _sample(s, _kInkStep)) {
        total++;
        var hit = false;
        for (var i = 0; i < ink.length; i++) {
          if ((ink[i].at - at).distanceSquared > near) continue;
          final d = ink[i].dir;
          // Un punto de la letra vale con cualquier toque; un toque suelto
          // no vale como línea.
          if (dir == null ||
              (d != null &&
                  (d.dx * dir.dx + d.dy * dir.dy).abs() >= _kMinAlignment)) {
            hit = true;
            useful[i] = true;
          }
        }
        if (hit) covered++;
      }
    }
    if (covered < total * _kGlyphCoverage) missing.add(t);
  }

  if (ink.length * _kInkStep > wanted * _kMaxInk ||
      useful.where((u) => u).length < ink.length * _kUsefulInk) {
    return TraceResult(TraceVerdict.scribble, missing);
  }
  final done = targets.length - missing.length;
  return TraceResult(
    done >= targets.length * _kDoneGlyphs
        ? TraceVerdict.ok
        : TraceVerdict.missing,
    missing,
  );
}
