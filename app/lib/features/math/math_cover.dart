import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/features/math/number_3d.dart';

/// Portada en 3D: números o signos en el cielo y objetos sobre el pasto.
class MathCover extends StatelessWidget {
  const MathCover({
    required this.text,
    required this.items,
    this.color = Tokens.blueAction,
    super.key,
  });

  /// Portada del mundo [world] (1 a 8).
  factory MathCover.world(int world) {
    final (text, items) = switch (world) {
      1 => ('1 2 3', [MathItem.manzana, MathItem.pato, MathItem.estrella]),
      2 => ('8 9 10', [MathItem.pez, MathItem.globo, MathItem.fresa]),
      3 => ('3 5 7', [MathItem.circulo, MathItem.cuadrado, MathItem.triangulo]),
      4 => ('11 20', [MathItem.flor, MathItem.carro, MathItem.pelota]),
      5 => ('2 + 1', [MathItem.manzana, MathItem.manzana, MathItem.fresa]),
      6 => ('3 − 1', [MathItem.globo, MathItem.globo, MathItem.globo]),
      7 => ('2 × 3', [MathItem.estrella, MathItem.estrella, MathItem.estrella]),
      _ => ('6 ÷ 3', [MathItem.pato, MathItem.pez, MathItem.pato]),
    };
    return MathCover(
      text: text,
      items: items,
      color: Tokens.optionColors[world % Tokens.optionColors.length],
    );
  }

  final String text;
  final List<MathItem> items;
  final Color color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final h = box.maxHeight;
      return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Tokens.sky,
              Tokens.skyLight,
              Tokens.grassLight,
              Tokens.grass,
            ],
            stops: [0, .62, .62, 1],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: h * .06,
              left: Tokens.s16,
              right: Tokens.s16,
              height: h * .5,
              child: FittedBox(
                child: Number3d(
                  text,
                  size: Tokens.fontNumberHero,
                  color: color,
                ),
              ),
            ),
            Positioned(
              bottom: h * .05,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final (i, item) in items.indexed)
                    Objeto3d(
                      item: item,
                      size: h * .42,
                      delay: Duration(milliseconds: 200 * i),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
