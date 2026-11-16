
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Dibuja el camino de tierra que une los niveles de un mundo: borde de tierra,
/// franja de arena y una línea de puntos al centro. Las marcas del tramo hacia
/// el nivel `j` son verdes si `j <= doneUpTo`, y blancas si no.
class PathPainter extends CustomPainter {
  PathPainter({required this.points, required this.doneUpTo});

  final List<Offset> points;

  /// Cantidad de niveles completados (de forma contigua) desde el inicio.
  final int doneUpTo;

  static const _dashOn = 2.0;
  static const _dashOff = 14.0;

  Path _segment(int j) {
    final p = points[j - 1];
    final q = points[j];
    final midY = (p.dy + q.dy) / 2;
    return Path()
      ..moveTo(p.dx, p.dy)
      ..cubicTo(p.dx, midY, q.dx, midY, q.dx, q.dy);
  }

  Paint _stroke(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = width
    ..color = color;

  @override
  void paint(Canvas canvas, Size size) {
    final segments = [for (var j = 1; j < points.length; j++) _segment(j)];
    // Capa por capa para que un tramo no tape las marcas del anterior.
    final dirt = _stroke(Tokens.dirt, 34);
    for (final s in segments) {
      canvas.drawPath(s, dirt);
    }
    final sand = _stroke(Tokens.sand, 26);
    for (final s in segments) {
      canvas.drawPath(s, sand);
    }
    final walked = _stroke(Tokens.success, 4);
    final pending = _stroke(Tokens.white, 4);
    for (var i = 0; i < segments.length; i++) {
      final paint = i + 1 <= doneUpTo ? walked : pending;
      for (final m in segments[i].computeMetrics()) {
        for (var d = 0.0; d < m.length; d += _dashOn + _dashOff) {
          canvas.drawPath(
            m.extractPath(d, (d + _dashOn).clamp(0, m.length)),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(PathPainter old) =>
      old.doneUpTo != doneUpTo || !listEquals(old.points, points);
}
