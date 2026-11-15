import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Dibuja el camino curvo que une los niveles de un mundo.
/// El tramo hacia el nivel `j` se pinta de verde si `j <= doneUpTo`.
class PathPainter extends CustomPainter {
  PathPainter({required this.points, required this.doneUpTo});

  final List<Offset> points;

  /// Cantidad de niveles completados (de forma contigua) desde el inicio.
  final int doneUpTo;

  static const _done = Color(0xFF4CB963);
  static const _todo = Color(0x99FFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    for (var j = 1; j < points.length; j++) {
      final p = points[j - 1];
      final q = points[j];
      final midY = (p.dy + q.dy) / 2;
      final path = Path()
        ..moveTo(p.dx, p.dy)
        ..cubicTo(p.dx, midY, q.dx, midY, q.dx, q.dy);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 14
        ..color = j <= doneUpTo ? _done : _todo;
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(PathPainter old) =>
      old.doneUpTo != doneUpTo || !listEquals(old.points, points);
}
