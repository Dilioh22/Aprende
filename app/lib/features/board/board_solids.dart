import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Perspectiva de la pizarra y de las fichas: giran [x] y [y] radianes sobre
/// su centro, a [scale] de su tamaño.
Matrix4 solidMatrix(double x, double y, {double scale = 1}) =>
    Matrix4.identity()
      ..setEntry(3, 2, .0011)
      ..scaleByDouble(scale, scale, scale, 1)
      ..rotateX(x)
      ..rotateY(y);

/// Pinta un bloque de esquinas redondas con grosor real: capas del lateral,
/// de atrás hacia delante, vistas con la [matrix] del cuerpo (centrado en el
/// origen). El llamador dibuja después la cara de delante.
void _paintBody(
  Canvas canvas,
  Matrix4 matrix,
  RRect face,
  double depth,
  Color side,
) {
  const layers = 9;
  for (var i = layers; i >= 0; i--) {
    final t = i / layers;
    canvas
      ..save()
      ..transform(
        (matrix.clone()..translateByDouble(0, 0, depth * t, 1)).storage,
      )
      ..drawRRect(
        face,
        Paint()..color = Color.lerp(side, Tokens.ink, .12 + .28 * t)!,
      )
      ..restore();
  }
}

/// Ficha de letra: un cubo de plástico. [matrix] es su giro; [lift], de 0 a 1,
/// cuánto está levantada (aleja la sombra).
class TilePainter extends CustomPainter {
  TilePainter({required this.matrix, required this.color, required this.lift});

  final Matrix4 matrix;
  final Color color;
  final double lift;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Rect.fromCenter(center: Offset.zero, width: s, height: s);
    final face = RRect.fromRectAndRadius(rect, Radius.circular(s * .24));
    canvas
      ..save()
      ..translate(s / 2, s / 2);

    // Sombra en la mesa o en la pizarra.
    canvas.drawRRect(
      face.shift(Offset(s * .05 * lift, s * (.12 + .34 * lift))),
      Paint()
        ..color = Tokens.ink.withValues(alpha: .34 - .14 * lift)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * (.05 + .1 * lift)),
    );
    _paintBody(canvas, matrix, face, s * .42, color);

    canvas
      ..transform(matrix.storage)
      ..drawRRect(
        face,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(color, Tokens.white, .22)!,
              color,
              Color.lerp(color, Tokens.ink, .10)!,
            ],
            stops: const [0, .5, 1],
          ).createShader(rect),
      )
      // Canto pulido: luz arriba, sombra abajo.
      ..drawRRect(
        face.deflate(s * .035),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * .04
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Tokens.white.withValues(alpha: .7),
              Tokens.white.withValues(alpha: 0),
              Tokens.ink.withValues(alpha: .18),
            ],
          ).createShader(rect),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(TilePainter old) =>
      old.matrix != matrix || old.color != color || old.lift != lift;
}

/// Pizarra verde con marco de madera, repisa, tizas y borrador.
class BoardPainter extends CustomPainter {
  BoardPainter({required this.matrix});

  final Matrix4 matrix;

  /// Ancho del marco.
  static const frame = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: size.width,
      height: size.height,
    );
    final outer = RRect.fromRectAndRadius(rect, const Radius.circular(20));
    final slate = RRect.fromRectAndRadius(
      rect.deflate(frame),
      const Radius.circular(10),
    );
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..drawRRect(
        outer.shift(const Offset(0, 16)),
        Paint()
          ..color = Tokens.ink.withValues(alpha: .28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    _paintBody(canvas, matrix, outer, 46, Tokens.boardWoodDark);

    canvas
      ..transform(matrix.storage)
      ..drawRRect(
        outer,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(Tokens.boardWood, Tokens.white, .35)!,
              Tokens.boardWood,
            ],
          ).createShader(rect),
      )
      ..drawRRect(
        slate,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.4, -.6),
            radius: 1.3,
            colors: [Tokens.boardLight, Tokens.boardDark],
          ).createShader(rect),
      );
    _dust(canvas, slate);
    // El marco sobresale: da sombra al borde de arriba de la pizarra.
    canvas
      ..save()
      ..clipRRect(slate)
      ..drawRRect(
        slate.shift(const Offset(0, 3)).inflate(3),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = Tokens.ink.withValues(alpha: .35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..restore();
    _ledge(canvas, rect);
    canvas.restore();
  }

  /// Borrones de tiza, siempre en el mismo sitio.
  void _dust(Canvas canvas, RRect slate) {
    final random = Random(4);
    canvas
      ..save()
      ..clipRRect(slate);
    for (var i = 0; i < 7; i++) {
      final c = Offset(
        slate.left + random.nextDouble() * slate.width,
        slate.top + random.nextDouble() * slate.height,
      );
      final r = 30 + random.nextDouble() * 40;
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(-.35)
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 3, height: r * .7),
          Paint()
            ..color = Tokens.white.withValues(alpha: .05)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        )
        ..restore();
    }
    canvas.restore();
  }

  void _ledge(Canvas canvas, Rect rect) {
    void bar(Rect r, Color color, [double radius = 4]) {
      final shape = RRect.fromRectAndRadius(r, Radius.circular(radius));
      canvas
        ..drawRRect(
          shape.shift(const Offset(0, 3)),
          Paint()..color = Tokens.ink.withValues(alpha: .3),
        )
        ..drawRRect(
          shape,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(color, Tokens.white, .45)!,
                color,
                Color.lerp(color, Tokens.ink, .25)!,
              ],
            ).createShader(r),
        );
    }

    final y = rect.bottom - frame;
    bar(
      Rect.fromLTRB(rect.left + 22, y + 1, rect.right - 22, y + 10),
      Tokens.boardWood,
    );
    final chalks = [Tokens.white, Tokens.pink, Tokens.gold];
    for (final (i, c) in chalks.indexed) {
      bar(Rect.fromLTWH(rect.left + 34 + i * 30, y - 5, 24, 7), c, 3.5);
    }
    bar(Rect.fromLTWH(rect.right - 80, y - 11, 42, 13), Tokens.blueAction);
    bar(Rect.fromLTWH(rect.right - 80, y - 3, 42, 5), Tokens.cream, 2);
  }

  @override
  bool shouldRepaint(BoardPainter old) => old.matrix != matrix;
}

/// Casilla punteada dibujada con tiza.
class ChalkSlotPainter extends CustomPainter {
  const ChalkSlotPainter({required this.active});

  /// La ficha que se arrastra caería aquí.
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(2),
      Radius.circular(size.width * .24),
    );
    if (active) {
      canvas.drawRRect(
        shape,
        Paint()..color = Tokens.white.withValues(alpha: .28),
      );
    }
    final paint = Paint()
      ..color = Tokens.white.withValues(alpha: active ? 1 : .75)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    for (final metric in (Path()..addRRect(shape)).computeMetrics()) {
      final dashes = max(8, (metric.length / 13).round());
      final step = metric.length / dashes;
      for (var i = 0; i < dashes; i++) {
        canvas.drawPath(
          metric.extractPath(i * step, (i + .55) * step),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(ChalkSlotPainter old) => old.active != active;
}

/// Pared clara y mesa de madera donde esperan las fichas.
class RoomPainter extends CustomPainter {
  const RoomPainter({required this.tableTop});

  /// Altura a la que empieza la mesa.
  final double tableTop;

  @override
  void paint(Canvas canvas, Size size) {
    final table = Rect.fromLTRB(0, tableTop, size.width, size.height);
    canvas
      ..drawRect(
        table,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: Tokens.boardTable,
          ).createShader(table),
      )
      ..drawRect(
        Rect.fromLTWH(0, tableTop, size.width, 3),
        Paint()..color = Tokens.white.withValues(alpha: .5),
      );
    // Tablas que se abren hacia quien mira.
    final seam = Paint()
      ..color = Tokens.boardWoodDark.withValues(alpha: .22)
      ..strokeWidth = 2;
    for (var i = -3; i <= 3; i++) {
      final x = size.width / 2;
      canvas.drawLine(
        Offset(x + i * size.width * .17, tableTop + 3),
        Offset(x + i * size.width * .28, size.height),
        seam,
      );
    }
  }

  @override
  bool shouldRepaint(RoomPainter old) => old.tableTop != tableTop;
}
