import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/games/areas.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/features/games/game_covers.dart';
import 'package:silabilandia/features/games/game_widgets.dart';
import 'package:silabilandia/features/math/number_3d.dart';

/// Portada 3D de un área.
class AreaCover extends StatelessWidget {
  const AreaCover(this.area, {super.key});

  final Area area;

  @override
  Widget build(BuildContext context) {
    Widget row(List<Widget> children) => Cover(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: children,
      ),
    );
    return switch (area) {
      Area.letras => row(const [
        Number3d('A b', size: 92, color: Tokens.pink),
        Objeto3d(item: MathItem.pato, size: 92),
      ]),
      Area.escritura => const TraceCover(),
      Area.numeros => row(const [Number3d('1 2 3', size: 96)]),
      Area.conteo => row(const [
        CountedItems(MathItem.manzana, 5, size: 124),
        Number3d('5', size: 96),
      ]),
      Area.matematicas => row(const [
        Number3d('2 + 1', size: 96, color: Tokens.pink),
      ]),
      Area.logica => const GameCover(Game.logica),
      Area.rompecabezas => const GameCover(Game.rompecabezas),
      Area.memoria => const GameCover(Game.memoria),
      Area.emociones => const GameCover(Game.emociones),
      Area.creatividad => const CreateCover(),
    };
  }
}

/// Tarjeta para marcar un área; [order] es su lugar entre las elegidas.
class AreaChoice extends StatelessWidget {
  const AreaChoice({
    required this.area,
    required this.order,
    required this.onTap,
    super.key,
  });

  final Area area;

  /// 1, 2 o 3; null si no está elegida.
  final int? order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: order != null,
    enabled: onTap != null,
    label: area.title,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: onTap == null ? .45 : 1,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Tokens.white,
            borderRadius: BorderRadius.circular(Tokens.radiusM),
            boxShadow: const [Tokens.shadowM],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Tokens.radiusM),
            border: Border.all(
              color: order == null ? Tokens.white : Tokens.success,
              width: 5,
            ),
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: AreaCover(area)),
                  SizedBox(
                    height: 40,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Tokens.s8,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          area.title,
                          style: const TextStyle(
                            fontSize: Tokens.fontSmall,
                            fontWeight: FontWeight.bold,
                            color: Tokens.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (order case final order?)
                Positioned(
                  right: Tokens.s8,
                  top: Tokens.s8,
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: Tokens.success,
                    child: Text(
                      '$order',
                      style: const TextStyle(
                        fontSize: Tokens.fontSmall,
                        fontWeight: FontWeight.bold,
                        color: Tokens.ink,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
