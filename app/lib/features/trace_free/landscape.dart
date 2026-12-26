import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/features/games/game_widgets.dart';

/// Paisaje de la hoja: en líneas mientras se traza, y a todo color ([t] = 1)
/// al terminar.
class LandscapePainter extends CustomPainter {
  LandscapePainter(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final on = t.value;

    /// Cada parte se colorea un poco después que la anterior.
    var turn = 0;
    void part(Path p, List<Color> colors) {
      final k = ((on * 1.7) - turn++ * .09).clamp(0.0, 1.0);
      final r = p.getBounds();
      if (k > 0) {
        canvas
          ..drawPath(
            p.shift(Offset(0, 3 * k)),
            Paint()..color = shade(colors.last).withValues(alpha: k),
          )
          ..drawPath(
            p,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [for (final c in colors) c.withValues(alpha: k)],
              ).createShader(r),
          );
      } else {
        canvas.drawPath(p, Paint()..color = Tokens.white);
      }
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..color = Color.lerp(Tokens.lockedGrey, Tokens.ink, on * .5)!,
      );
    }

    canvas
      ..save()
      ..clipRect(Offset.zero & s);
    part(Path()..addRect((Offset.zero & s).inflate(4)), [
      Tokens.skyLight,
      Tokens.sky,
    ]);
    // Arcoíris detrás de las montañas.
    for (var i = 0; i < 5; i++) {
      final r = h * (.92 - i * .09);
      part(
        Path()..addArc(
          Rect.fromCircle(center: Offset(w * .5, h * .95), radius: r),
          pi,
          pi,
        ),
        [kRainbow[i], kRainbow[i]],
      );
    }
    part(
      Path()..addOval(
        Rect.fromCircle(center: Offset(w * .88, h * .22), radius: h * .13),
      ),
      const [Tokens.glowYellow, Tokens.gold],
    );
    Path mountain(double x, double top, double half) => Path()
      ..moveTo(w * (x - half), h)
      ..lineTo(w * x, h * top)
      ..lineTo(w * (x + half), h)
      ..close();
    part(mountain(.2, .3, .24), [
      Color.lerp(Tokens.worldAccents[2], Tokens.white, .5)!,
      Tokens.worldAccents[2],
    ]);
    part(mountain(.45, .45, .2), const [
      Tokens.syllableBlue,
      Tokens.blueAction,
    ]);
    part(
      Path()
        ..moveTo(0, h * .8)
        ..quadraticBezierTo(w * .3, h * .66, w * .62, h * .8)
        ..quadraticBezierTo(w * .85, h * .9, w, h * .74)
        ..lineTo(w, h + 4)
        ..lineTo(0, h + 4)
        ..close(),
      const [Tokens.grassLight, Tokens.grass],
    );
    // Casita.
    part(
      Path()..addRect(Rect.fromLTWH(w * .7, h * .56, w * .13, h * .28)),
      const [Tokens.cream, Tokens.sand],
    );
    part(
      Path()
        ..moveTo(w * .67, h * .58)
        ..lineTo(w * .765, h * .34)
        ..lineTo(w * .86, h * .58)
        ..close(),
      const [Tokens.pink, Tokens.learnWrongBorder],
    );
    part(
      Path()..addRect(Rect.fromLTWH(w * .745, h * .68, w * .04, h * .16)),
      const [Tokens.boardWood, Tokens.boardWoodDark],
    );
    // Árbol.
    part(
      Path()..addRect(Rect.fromLTWH(w * .565, h * .66, w * .025, h * .2)),
      const [Tokens.boardWood, Tokens.boardWoodDark],
    );
    part(
      Path()..addOval(
        Rect.fromCircle(center: Offset(w * .5775, h * .55), radius: h * .17),
      ),
      const [Tokens.successLight, Tokens.success],
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(LandscapePainter old) => old.t != t;
}

/// Hoja gruesa que cuelga de un gancho.
class HangingSheetPainter extends CustomPainter {
  const HangingSheetPainter();

  /// Alto del gancho, encima de la hoja.
  static const hook = 34.0;

  @override
  void paint(Canvas canvas, Size s) {
    final sheet = RRect.fromLTRBR(
      0,
      hook,
      s.width,
      s.height,
      const Radius.circular(Tokens.radiusL),
    );
    final cx = s.width / 2;
    canvas
      ..drawRRect(
        sheet.shift(const Offset(0, 8)),
        Paint()
          ..color = Tokens.ink.withValues(alpha: .25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawRRect(
        sheet.shift(const Offset(0, 5)),
        Paint()..color = Tokens.lockedGrey,
      )
      ..drawRRect(sheet, Paint()..color = Tokens.cream);
    // Pinza y gancho.
    final wire = Path()
      ..moveTo(cx, hook)
      ..lineTo(cx, 16)
      ..arcTo(
        Rect.fromCircle(center: Offset(cx - 8, 14), radius: 8),
        0,
        -pi * 1.2,
        false,
      );
    canvas
      ..drawPath(
        wire,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = shade(Tokens.lockedGrey, .4),
      )
      ..drawRRect(
        RRect.fromLTRBR(
          cx - 34,
          hook - 8,
          cx + 34,
          hook + 14,
          const Radius.circular(8),
        ),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Tokens.boardWood, Tokens.boardWoodDark],
          ).createShader(Rect.fromLTRB(cx, hook - 8, cx + 1, hook + 14)),
      );
  }

  @override
  bool shouldRepaint(HangingSheetPainter old) => false;
}
