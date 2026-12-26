import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/games/game_activity.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/features/lesson/option_button.dart';

/// [c] más oscuro, para el canto de las piezas.
Color shade(Color c, [double by = .3]) => Color.lerp(c, Tokens.ink, by)!;

/// Ficha gruesa que se hunde al tocarla. Con `right` salta y con `wrong`
/// se sacude; una insignia lo dice además del color.
class SlabButton extends StatefulWidget {
  const SlabButton({
    required this.child,
    required this.label,
    required this.onTap,
    this.color = Tokens.white,
    this.state = OptionState.idle,
    this.width,
    this.height,
    this.depth = 8,
    this.radius = Tokens.radiusM,
    super.key,
  });

  final Widget child;

  /// Lo que dice el lector de pantalla.
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final OptionState state;
  final double? width;
  final double? height;
  final double depth;
  final double radius;

  @override
  State<SlabButton> createState() => _SlabButtonState();
}

class _SlabButtonState extends State<SlabButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: 1,
  );
  bool _down = false;

  @override
  void didUpdateWidget(SlabButton old) {
    super.didUpdateWidget(old);
    final moves =
        widget.state == OptionState.right || widget.state == OptionState.wrong;
    if (old.state != widget.state &&
        moves &&
        !MediaQuery.disableAnimationsOf(context)) {
      unawaited(_ctrl.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final right = widget.state == OptionState.right;
    final wrong = widget.state == OptionState.wrong;
    final edge = right
        ? Tokens.success
        : wrong
        ? Tokens.danger
        : shade(widget.color, .22);
    final press = _down ? widget.depth * .7 : 0.0;
    final body = Stack(
      clipBehavior: Clip.none,
      children: [
        // El canto: la misma ficha más abajo y más oscura.
        Positioned.fill(
          top: widget.depth,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: edge,
              borderRadius: BorderRadius.circular(widget.radius),
              boxShadow: const [Tokens.shadowM],
            ),
          ),
        ),
        Transform.translate(
          offset: Offset(0, press),
          child: Container(
            width: widget.width,
            height: widget.height == null
                ? null
                : widget.height! - widget.depth,
            margin: EdgeInsets.only(bottom: widget.depth),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(widget.color, Tokens.white, .35)!,
                  widget.color,
                ],
              ),
              border: Border.all(
                color: right || wrong ? edge : Tokens.white,
                width: 3,
              ),
            ),
            child: widget.child,
          ),
        ),
        if (right || wrong)
          Positioned(
            top: -8,
            right: -8,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: Tokens.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                right ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: edge,
                size: 30,
              ),
            ),
          ),
      ],
    );
    return Semantics(
      button: widget.onTap != null,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: widget.onTap == null
            ? null
            : (_) => setState(() => _down = true),
        onTapUp: widget.onTap == null
            ? null
            : (_) => setState(() => _down = false),
        onTapCancel: widget.onTap == null
            ? null
            : () => setState(() => _down = false),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, child) {
            final t = _ctrl.value;
            return Transform.translate(
              offset: Offset(wrong ? 9 * sin(4 * pi * t) * (1 - t) : 0, 0),
              child: Transform.scale(
                scale: right ? 1 + .12 * sin(pi * t) : 1,
                child: child,
              ),
            );
          },
          child: body,
        ),
      ),
    );
  }
}

/// La sombra de [child]: su silueta de un solo color.
class Silhouette extends StatelessWidget {
  const Silhouette({
    required this.child,
    this.color = Tokens.syllableBlue,
    super.key,
  });

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => ColorFiltered(
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    child: child,
  );
}

Color tintColor(Tint t) => switch (t) {
  Tint.rojo => Tokens.learnWrongBorder,
  Tint.azul => Tokens.blueAction,
  Tint.amarillo => Tokens.gold,
  Tint.verde => Tokens.success,
};

/// Pinta un objeto 3D de otro color sin perder sus luces y sombras.
ColorFilter _tintFilter(Color c) {
  // Brillo de cada punto (la suma pasa de 1 para que no quede apagado).
  const r = .45;
  const g = .75;
  const b = .25;
  return ColorFilter.matrix([
    for (final k in [c.r, c.g, c.b]) ...[r * k, g * k, b * k, 0, 18],
    0, 0, 0, 1, 0, //
  ]);
}

/// Objeto de "Agrupa": teñido si hace falta, y más chico si es pequeño.
class SortItemView extends StatelessWidget {
  const SortItemView(this.data, {required this.size, this.jugada, super.key});

  final SortItem data;
  final double size;
  final Object? jugada;

  @override
  Widget build(BuildContext context) {
    final side = data.big ? size : size * .5;
    Widget item = Objeto3d(item: data.item, size: side, jugada: jugada);
    if (data.tint case final tint?) {
      item = ColorFiltered(
        colorFilter: _tintFilter(tintColor(tint)),
        child: item,
      );
    }
    return SizedBox.square(
      dimension: size,
      child: Align(alignment: Alignment.bottomCenter, child: item),
    );
  }

  /// "círculo rojo", "pato pequeño".
  static String label(SortItem d, {bool bySize = false}) => [
    d.item.singular,
    if (d.tint case final t?) t.name,
    if (bySize) d.big ? 'grande' : 'pequeño',
  ].join(' ');
}

/// [n] objetos en filas de hasta tres, que caben en un cuadro de [size].
class CountedItems extends StatelessWidget {
  const CountedItems(this.item, this.n, {required this.size, super.key});

  final MathItem item;
  final int n;
  final double size;

  @override
  Widget build(BuildContext context) {
    final columns = n <= 1 ? 1 : (n <= 4 ? 2 : 3);
    final rows = (n / columns).ceil();
    final side = size / max(columns, rows);
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < n; i++) Objeto3d(item: item, size: side),
          ],
        ),
      ),
    );
  }
}

const List<Color> kRainbow = [
  Tokens.learnWrongBorder,
  Tokens.accent,
  Tokens.gold,
  Tokens.success,
  Tokens.blueAction,
  Tokens.pink,
];
