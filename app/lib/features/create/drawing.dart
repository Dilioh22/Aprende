import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/features/games/game_widgets.dart';

/// Colores para dibujar y colorear. Se guardan por su posición: los nuevos
/// van siempre al final.
const kPaints = [
  Tokens.learnWrongBorder,
  Tokens.accent,
  Tokens.gold,
  Tokens.success,
  Tokens.syllableBlue,
  Tokens.blueAction,
  Tokens.pink,
  Tokens.dirt,
  Tokens.white,
  Tokens.ink,
];

const kPaintNames = [
  'rojo', 'naranja', 'amarillo', 'verde', 'celeste', 'azul', 'rosado', //
  'café', 'blanco', 'negro',
];

Color paintColor(int i) => kPaints[i.clamp(0, kPaints.length - 1)];

/// Líneas gruesas con volumen, como de plastilina.
class DrawingPainter extends CustomPainter {
  const DrawingPainter(this.lines);

  final List<DrawnLine> lines;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    for (final l in lines) {
      _line(canvas, size, l);
    }
    canvas.restore();
  }

  void _line(Canvas canvas, Size size, DrawnLine l) {
    if (l.points.length < 2) return;
    final k = size.width / 1000;
    final width = l.width * k;
    final path = Path()..moveTo(l.points[0] * k, l.points[1] * k);
    if (l.points.length == 2) {
      // Un toque es un punto.
      path.lineTo(l.points[0] * k + .1, l.points[1] * k);
    }
    // Curva por los puntos medios: el trazo del dedo no se ve quebrado.
    for (var i = 2; i < l.points.length - 2; i += 2) {
      final x = l.points[i] * k;
      final y = l.points[i + 1] * k;
      path.quadraticBezierTo(
        x,
        y,
        (x + l.points[i + 2] * k) / 2,
        (y + l.points[i + 3] * k) / 2,
      );
    }
    if (l.points.length > 2) {
      path.lineTo(l.points[l.points.length - 2] * k, l.points.last * k);
    }
    Paint pen(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final rainbow = l.color == DrawnLine.rainbow;
    final base = rainbow ? Tokens.worldAccents[2] : paintColor(l.color);
    final top = pen(base, width * .86);
    if (rainbow) {
      top.shader = const LinearGradient(
        colors: kRainbow,
        tileMode: TileMode.mirror,
      ).createShader(Rect.fromLTWH(0, 0, size.width * .6, size.width * .6));
    }
    canvas
      ..drawPath(
        path.shift(Offset(0, width * .14)),
        pen(shade(base, .35), width),
      )
      ..drawPath(path, top)
      ..drawPath(
        path.shift(Offset(-width * .1, -width * .18)),
        pen(Tokens.white.withValues(alpha: .4), width * .18),
      );
  }

  @override
  bool shouldRepaint(DrawingPainter old) => true;
}

/// Bote de pintura: bola con brillo; el elegido crece.
class PaintDot extends StatelessWidget {
  const PaintDot({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
    super.key,
  });

  /// Null es el arcoíris.
  final Color? color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = color;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: Tokens.minTouch,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: selected ? 58 : 44,
              height: selected ? 58 : 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: c == null
                    ? const SweepGradient(
                        colors: [...kRainbow, Tokens.learnWrongBorder],
                      )
                    : RadialGradient(
                        center: const Alignment(-.4, -.5),
                        colors: [
                          Color.lerp(c, Tokens.white, .6)!,
                          c,
                          shade(c, .25),
                        ],
                        stops: const [0, .55, 1],
                      ),
                border: Border.all(
                  color: selected ? Tokens.ink : Tokens.white,
                  width: selected ? 4 : 3,
                ),
                boxShadow: const [Tokens.shadowS],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
