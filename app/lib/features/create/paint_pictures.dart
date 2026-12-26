import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/features/create/drawing.dart';
import 'package:silabilandia/features/games/game_widgets.dart';

/// Parte de una figura, en un lienzo de 100 x 100.
class PaintPart {
  const PaintPart(this.name, this.path);

  final String name;
  final Path path;
}

class PaintPicture {
  const PaintPicture(this.name, this.parts);

  final String name;

  /// De atrás hacia adelante.
  final List<PaintPart> parts;

  /// Parte de más adelante en el punto [at], o null.
  int? partAt(Offset at) {
    for (var i = parts.length - 1; i >= 0; i--) {
      if (parts[i].path.contains(at)) return i;
    }
    return null;
  }
}

Path _oval(double x, double y, double rx, double ry, [double turn = 0]) {
  final p = Path()
    ..addOval(
      Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
    );
  return p.transform(
    (Matrix4.translationValues(x, y, 0)..rotateZ(turn)).storage,
  );
}

Path _box(double l, double t, double r, double b, [double radius = 2]) =>
    Path()..addRRect(
      RRect.fromLTRBR(l, t, r, b, Radius.circular(radius)),
    );

Path _poly(List<(double, double)> points) =>
    Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true);

/// Pétalo que sale de (50, 38) con el giro [turn].
Path _petal(double turn) => _oval(
  50 + 17 * sin(turn),
  36 - 17 * cos(turn),
  10,
  13,
  turn,
);

/// Figuras para colorear. Se guardan por su posición: las nuevas van al final
/// y sus partes no cambian de orden.
final List<PaintPicture> kPaintPictures = [
  PaintPicture('casa', [
    PaintPart('chimenea', _box(66, 14, 76, 36)),
    PaintPart('pared', _box(20, 42, 80, 90)),
    PaintPart('techo', _poly([(10, 45), (50, 12), (90, 45)])),
    PaintPart('puerta', _box(42, 62, 58, 90)),
    PaintPart('ventana izquierda', _box(25, 54, 38, 68)),
    PaintPart('ventana derecha', _box(62, 54, 75, 68)),
  ]),
  PaintPicture('flor', [
    PaintPart('tallo', _box(47.5, 48, 52.5, 94)),
    PaintPart('hoja izquierda', _oval(34, 76, 14, 6.5, .5)),
    PaintPart('hoja derecha', _oval(66, 70, 14, 6.5, -.5)),
    for (var i = 0; i < 6; i++)
      PaintPart('pétalo ${i + 1}', _petal(i * pi / 3)),
    PaintPart('centro', _oval(50, 36, 10, 10)),
  ]),
  PaintPicture('pez', [
    PaintPart('cola', _poly([(72, 50), (95, 28), (89, 50), (95, 72)])),
    PaintPart('aleta de arriba', _poly([(36, 32), (52, 10), (64, 34)])),
    PaintPart('aleta de abajo', _poly([(42, 66), (50, 86), (62, 66)])),
    PaintPart('cuerpo', _oval(46, 50, 36, 23)),
    PaintPart(
      'raya',
      Path.combine(
        PathOperation.intersect,
        _oval(46, 50, 36, 23),
        _box(48, 20, 58, 80),
      ),
    ),
    PaintPart('ojo', _oval(27, 44, 5.5, 5.5)),
  ]),
  PaintPicture('barco', [
    PaintPart('mástil', _box(48, 10, 52, 64)),
    PaintPart('vela grande', _poly([(55, 12), (55, 58), (88, 58)])),
    PaintPart('vela chica', _poly([(45, 22), (45, 58), (18, 58)])),
    PaintPart('casco', _poly([(8, 64), (92, 64), (78, 86), (22, 86)])),
    PaintPart('ventana izquierda', _oval(36, 74, 5, 5)),
    PaintPart('ventana derecha', _oval(62, 74, 5, 5)),
  ]),
  PaintPicture('mariposa', [
    PaintPart('ala de arriba izquierda', _oval(28, 34, 21, 17, .5)),
    PaintPart('ala de arriba derecha', _oval(72, 34, 21, 17, -.5)),
    PaintPart('ala de abajo izquierda', _oval(33, 67, 16, 14, -.5)),
    PaintPart('ala de abajo derecha', _oval(67, 67, 16, 14, .5)),
    PaintPart('mancha izquierda', _oval(26, 33, 8, 7)),
    PaintPart('mancha derecha', _oval(74, 33, 8, 7)),
    PaintPart('cuerpo', _oval(50, 52, 6, 27)),
    PaintPart('cabeza', _oval(50, 21, 8.5, 8.5)),
  ]),
  PaintPicture('cohete', [
    PaintPart('fuego', _poly([(40, 78), (50, 97), (60, 78)])),
    PaintPart('aleta izquierda', _poly([(34, 54), (16, 80), (36, 76)])),
    PaintPart('aleta derecha', _poly([(66, 54), (84, 80), (64, 76)])),
    PaintPart(
      'cuerpo',
      Path()
        ..moveTo(33, 34)
        ..lineTo(67, 34)
        ..cubicTo(71, 54, 69, 68, 63, 80)
        ..lineTo(37, 80)
        ..cubicTo(31, 68, 29, 54, 33, 34)
        ..close(),
    ),
    PaintPart(
      'punta',
      Path()
        ..moveTo(33, 35)
        ..quadraticBezierTo(37, 14, 50, 4)
        ..quadraticBezierTo(63, 14, 67, 35)
        ..close(),
    ),
    PaintPart('ventana', _oval(50, 52, 9, 9)),
  ]),
];

/// Pinta la figura como piezas gruesas, una sobre otra.
class PaintPicturePainter extends CustomPainter {
  const PaintPicturePainter(this.picture, this.colors);

  final PaintPicture picture;
  final List<int?> colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(
        (size.width - size.shortestSide) / 2,
        (size.height - size.shortestSide) / 2,
      )
      ..scale(size.shortestSide / 100);
    for (final (i, part) in picture.parts.indexed) {
      final chosen = i < colors.length ? colors[i] : null;
      final c = chosen == null ? Tokens.white : paintColor(chosen);
      final edge = chosen == null ? Tokens.lockedGrey : shade(c, .35);
      final r = part.path.getBounds();
      canvas.drawPath(
        part.path.shift(const Offset(0, 3.4)),
        Paint()
          ..color = Tokens.ink.withValues(alpha: .22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      );
      for (var d = 2.4; d > 0; d -= .4) {
        canvas.drawPath(
          part.path.shift(Offset(0, d)),
          Paint()..color = edge,
        );
      }
      canvas
        ..drawPath(
          part.path,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-.4, -.6),
              radius: 1.1,
              colors: [
                Color.lerp(c, Tokens.white, .45)!,
                c,
                shade(c, chosen == null ? .06 : .16),
              ],
              stops: const [0, .55, 1],
            ).createShader(r),
        )
        ..drawPath(
          part.path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .9
            ..strokeJoin = StrokeJoin.round
            ..color = Tokens.ink.withValues(alpha: .75),
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PaintPicturePainter old) => true;
}
