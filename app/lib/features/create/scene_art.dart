import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/figura_3d.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/features/games/first_letter_view.dart';
import 'package:silabilandia/features/games/game_widgets.dart';

/// Fondos de "Mi escena".
const kSceneNames = ['Bosque', 'Playa', 'Noche', 'Ciudad'];

CustomPainter scenePainter(int background) => switch (background) {
  1 => const _BeachPainter(),
  2 => const _NightPainter(),
  3 => const _CityPainter(),
  _ => const ForestPainter(),
};

/// Bola con luz arriba a la izquierda (sol, luna, arbustos).
void _ball(Canvas canvas, Offset at, double r, Color c) => canvas.drawCircle(
  at,
  r,
  Paint()
    ..shader = RadialGradient(
      center: const Alignment(-.4, -.5),
      colors: [Color.lerp(c, Tokens.white, .5)!, c, shade(c, .18)],
      stops: const [0, .6, 1],
    ).createShader(Rect.fromCircle(center: at, radius: r)),
);

void _fill(Canvas canvas, Rect r, List<Color> colors) => canvas.drawRect(
  r,
  Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
    ).createShader(r),
);

class _BeachPainter extends CustomPainter {
  const _BeachPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    _fill(canvas, Offset.zero & s, const [Tokens.sky, Tokens.skyLight]);
    _ball(canvas, Offset(w * .82, h * .16), s.shortestSide * .1, Tokens.gold);
    _fill(canvas, Rect.fromLTRB(0, h * .48, w, h * .74), const [
      Tokens.blueAction,
      Tokens.syllableBlue,
    ]);
    final foam = Paint()
      ..color = Tokens.white.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final (x, y) in const [(.12, .54), (.5, .58), (.78, .53), (.3, .64)]) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(w * x, h * y),
          width: w * .14,
          height: h * .03,
        ),
        pi,
        pi,
        false,
        foam,
      );
    }
    final sand = Path()
      ..moveTo(0, h * .72)
      ..quadraticBezierTo(w * .3, h * .64, w * .6, h * .72)
      ..quadraticBezierTo(w * .85, h * .78, w, h * .7)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas
      ..drawPath(sand.shift(const Offset(0, -7)), Paint()..color = Tokens.white)
      ..drawPath(
        sand,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Tokens.sand, Tokens.boardWood],
          ).createShader(Rect.fromLTRB(0, h * .66, w, h)),
      );
  }

  @override
  bool shouldRepaint(_BeachPainter old) => false;
}

class _NightPainter extends CustomPainter {
  const _NightPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final deep = shade(Tokens.worldAccents[2], .6);
    _fill(canvas, Offset.zero & s, [deep, Tokens.worldAccents[2]]);
    final r = Random(4);
    for (var i = 0; i < 40; i++) {
      canvas.drawCircle(
        Offset(r.nextDouble() * w, r.nextDouble() * h * .6),
        1 + r.nextDouble() * 2,
        Paint()..color = Tokens.glowYellow,
      );
    }
    final moon = Offset(w * .78, h * .2);
    canvas.drawCircle(
      moon,
      s.shortestSide * .17,
      Paint()
        ..color = Tokens.glowYellow.withValues(alpha: .2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    _ball(canvas, moon, s.shortestSide * .12, Tokens.glowYellow);
    for (final (x, y, k) in const [
      (.15, 1.02, .5),
      (.55, 1.1, .6),
      (.95, 1.0, .5),
    ]) {
      _ball(
        canvas,
        Offset(w * x, h * y),
        s.shortestSide * k,
        shade(Tokens.grass, .5),
      );
    }
  }

  @override
  bool shouldRepaint(_NightPainter old) => false;
}

class _CityPainter extends CustomPainter {
  const _CityPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    _fill(canvas, Offset.zero & s, const [Tokens.sky, Tokens.lookSkyBottom]);
    for (final (i, (x, top, k)) in const [
      (.02, .3, .2),
      (.25, .42, .18),
      (.46, .22, .22),
      (.71, .38, .24),
    ].indexed) {
      final c = Tokens.optionColors[i];
      final front = Rect.fromLTWH(w * x, h * top, w * k, h * (.74 - top));
      final d = w * .035;
      // Costado y techo: el edificio tiene fondo.
      canvas
        ..drawPath(
          Path()
            ..moveTo(front.right, front.top)
            ..lineTo(front.right + d, front.top - d)
            ..lineTo(front.right + d, front.bottom)
            ..lineTo(front.right, front.bottom)
            ..close(),
          Paint()..color = shade(c, .4),
        )
        ..drawPath(
          Path()
            ..moveTo(front.left, front.top)
            ..lineTo(front.left + d, front.top - d)
            ..lineTo(front.right + d, front.top - d)
            ..lineTo(front.right, front.top)
            ..close(),
          Paint()..color = Color.lerp(c, Tokens.white, .5)!,
        );
      _fill(canvas, front, [Color.lerp(c, Tokens.white, .25)!, c]);
      final ww = front.width / 7;
      for (var y = front.top + ww; y < front.bottom - ww * 2; y += ww * 2.2) {
        for (final n in [1, 3, 5]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(front.left + ww * n, y, ww, ww * 1.4),
              const Radius.circular(2),
            ),
            Paint()..color = Tokens.glowYellow,
          );
        }
      }
    }
    _fill(canvas, Rect.fromLTRB(0, h * .74, w, h * .8), const [
      Tokens.grassLight,
      Tokens.grass,
    ]);
    _fill(canvas, Rect.fromLTRB(0, h * .8, w, h), [
      Tokens.lockedGrey,
      shade(Tokens.lockedGrey, .35),
    ]);
    for (var x = .04; x < 1; x += .2) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * x, h * .89, w * .1, h * .015),
          const Radius.circular(3),
        ),
        Paint()..color = Tokens.white,
      );
    }
  }

  @override
  bool shouldRepaint(_CityPainter old) => false;
}

/// Dibujo de un objeto pegado.
class StickerPicture extends StatelessWidget {
  const StickerPicture(this.sticker, {required this.size, super.key});

  final Sticker sticker;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (sticker.item case final item?) return Objeto3d(item: item, size: size);
    if (sticker.figure case final figure?) {
      return Figura3d(
        levelId: figure,
        estado: FiguraEstado.reposo,
        size: size,
        respaldo: SizedBox.square(dimension: size),
      );
    }
    return SizedBox.square(dimension: size);
  }
}

/// Lado de un objeto con escala 1, según el ancho de la escena.
double stickerSize(Size scene, Sticker s) => scene.shortestSide * .26 * s.scale;
