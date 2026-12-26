import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Corte de un rompecabezas de [columns] x [rows]: qué lado de cada pieza
/// lleva lengüeta y cuál hueco.
@immutable
class JigsawCut {
  JigsawCut(this.columns, this.rows, int seed) {
    final r = Random(seed);
    for (var i = 0; i < columns * rows; i++) {
      _right.add(r.nextBool() ? 1 : -1);
      _bottom.add(r.nextBool() ? 1 : -1);
    }
  }

  final int columns;
  final int rows;
  final List<int> _right = [];
  final List<int> _bottom = [];

  /// Lo que sobresale una lengüeta, en veces el lado corto de la pieza.
  static const tab = .25;

  /// Contorno de la pieza [i], con su esquina superior izquierda (sin
  /// lengüetas) en el origen.
  Path path(int i, Size cell) {
    final c = i % columns;
    final row = i ~/ columns;
    final top = row == 0 ? 0 : -_bottom[i - columns];
    final right = c == columns - 1 ? 0 : _right[i];
    final bottom = row == rows - 1 ? 0 : _bottom[i];
    final left = c == 0 ? 0 : -_right[i - 1];
    final reach = cell.shortestSide * tab / .27;
    final p = Path()..moveTo(0, 0);
    final corners = [
      Offset.zero,
      Offset(cell.width, 0),
      Offset(cell.width, cell.height),
      Offset(0, cell.height),
      Offset.zero,
    ];
    for (final (k, sign) in [top, right, bottom, left].indexed) {
      _side(p, corners[k], corners[k + 1], sign * reach);
    }
    return p..close();
  }

  /// Un lado de [a] a [b]; la lengüeta sale [reach] hacia afuera (o entra,
  /// si es negativo).
  static void _side(Path p, Offset a, Offset b, double reach) {
    if (reach == 0) {
      p.lineTo(b.dx, b.dy);
      return;
    }
    final along = b - a;
    final unit = along / along.distance;
    final out = Offset(unit.dy, -unit.dx) * reach;
    // El cuello mide lo mismo en lados largos y cortos.
    final width = reach.abs();
    final mid = a + along / 2;
    Offset at(double t, double u) => mid + unit * ((t - .5) * width) + out * u;
    void curve(Offset x, Offset y, Offset z) =>
        p.cubicTo(x.dx, x.dy, y.dx, y.dy, z.dx, z.dy);
    final start = at(.35, 0);
    p.lineTo(start.dx, start.dy);
    curve(at(.40, 0), at(.44, .04), at(.41, .10));
    curve(at(.34, .19), at(.40, .27), at(.50, .27));
    curve(at(.60, .27), at(.66, .19), at(.59, .10));
    curve(at(.56, .04), at(.60, 0), at(.65, 0));
    p.lineTo(b.dx, b.dy);
  }
}

/// Una pieza gruesa: el dibujo arriba y el canto de cartón abajo.
class PiecePainter extends CustomPainter {
  const PiecePainter({
    required this.cut,
    required this.index,
    required this.cell,
    this.image,
    this.color,
    this.lifted = false,
    this.placed = false,
  });

  final JigsawCut cut;
  final int index;

  /// Medida de la pieza en el tablero. El lienzo puede ser más chico (en la
  /// bandeja): se pinta a escala.
  final Size cell;
  final ui.Image? image;

  /// Color de la pieza si no lleva dibujo (portadas).
  final Color? color;
  final bool lifted;
  final bool placed;

  /// Aire alrededor de la pieza, donde caben las lengüetas.
  static double margin(Size cell) => cell.shortestSide * (JigsawCut.tab + .03);

  static Size fullSize(Size cell) =>
      Size(cell.width + 2 * margin(cell), cell.height + 2 * margin(cell));

  @override
  void paint(Canvas canvas, Size size) {
    final m = margin(cell);
    canvas
      ..save()
      ..scale(size.width / fullSize(cell).width)
      ..translate(m, m);
    final path = cut.path(index, cell);
    final thick = placed ? 0.0 : max(4, cell.shortestSide * .07).toDouble();
    if (!placed) {
      canvas.drawPath(
        path.shift(Offset(0, thick + (lifted ? 10 : 3))),
        Paint()
          ..color = Tokens.ink.withValues(alpha: .28)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, lifted ? 8 : 3),
      );
      final edge = color == null
          ? Tokens.boardWoodDark
          : Color.lerp(color, Tokens.ink, .35)!;
      for (var d = thick; d > 0; d--) {
        canvas.drawPath(path.shift(Offset(0, d)), Paint()..color = edge);
      }
    }
    final whole = Rect.fromLTWH(
      -(index % cut.columns) * cell.width,
      -(index ~/ cut.columns) * cell.height,
      cell.width * cut.columns,
      cell.height * cut.rows,
    );
    canvas
      ..save()
      ..clipPath(path);
    if (image case final image?) {
      paintPicture(canvas, whole, image);
    } else {
      canvas.drawPaint(
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(color, Tokens.white, .4)!,
              color ?? Tokens.accent,
            ],
          ).createShader(Offset.zero & cell),
      );
    }
    // Brillo arriba y sombra abajo, solo por dentro del borde.
    if (!placed) {
      canvas
        ..drawPath(
          path.shift(const Offset(1.5, 2)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = Tokens.white.withValues(alpha: .7),
        )
        ..drawPath(
          path.shift(const Offset(-1.5, -2)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = Tokens.ink.withValues(alpha: .18),
        );
    }
    canvas
      ..restore()
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = placed ? 1 : 1.5
          ..color = Tokens.boardWoodDark.withValues(alpha: placed ? .45 : .8),
      )
      ..restore();
  }

  /// El dibujo con un fondo que cambia de color de esquina a esquina: así las
  /// piezas sin dibujo también se distinguen.
  static void paintPicture(Canvas canvas, Rect whole, ui.Image image) {
    canvas
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        whole,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..drawRect(
        whole,
        Paint()
          ..blendMode = BlendMode.multiply
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Tokens.skyLight,
              Tokens.white,
              Tokens.white,
              Tokens.sand,
            ],
            stops: [0, .35, .6, 1],
          ).createShader(whole),
      );
  }

  @override
  bool shouldRepaint(PiecePainter old) =>
      old.image != image ||
      old.cell != cell ||
      old.lifted != lifted ||
      old.placed != placed ||
      old.index != index;
}

/// Tablero de madera con los huecos marcados.
class JigsawBoardPainter extends CustomPainter {
  const JigsawBoardPainter({
    required this.cut,
    required this.cell,
    required this.image,
    required this.ghost,
  });

  final JigsawCut cut;
  final Size cell;
  final ui.Image? image;
  final bool ghost;

  /// Marco alrededor de los huecos.
  static const frame = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(Tokens.radiusS),
    );
    final inner = (Offset.zero & size).deflate(frame);
    canvas
      ..drawRRect(
        outer.shift(const Offset(0, 6)),
        Paint()..color = Tokens.boardWoodDark,
      )
      ..drawRRect(
        outer,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Tokens.sand, Tokens.boardWood],
          ).createShader(outer.outerRect),
      )
      ..drawRect(inner, Paint()..color = Tokens.cream);
    if (image case final image? when ghost) {
      canvas.saveLayer(
        inner,
        Paint()..color = Tokens.ink.withValues(alpha: .25),
      );
      PiecePainter.paintPicture(canvas, inner, image);
      canvas.restore();
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Tokens.boardWoodDark.withValues(alpha: .45);
    for (var i = 0; i < cut.columns * cut.rows; i++) {
      canvas.drawPath(
        cut
            .path(i, cell)
            .shift(
              inner.topLeft +
                  Offset(
                    (i % cut.columns) * cell.width,
                    (i ~/ cut.columns) * cell.height,
                  ),
            ),
        line,
      );
    }
    // Sombra del marco sobre el fondo: se ve hundido.
    canvas.drawRect(
      Rect.fromLTWH(inner.left, inner.top, inner.width, 6),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Tokens.ink.withValues(alpha: .25),
            Tokens.ink.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, inner.top, 1, 6)),
    );
  }

  @override
  bool shouldRepaint(JigsawBoardPainter old) =>
      old.image != image || old.cell != cell;
}
