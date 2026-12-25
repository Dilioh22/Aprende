import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/avatars.dart';
import 'package:silabilandia/core/plural.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/data/db/app_database.dart';

/// Encabezado del mapa: título, píldoras de progreso y barra del jugador.
class MapHeader extends StatelessWidget {
  const MapHeader({
    required this.player,
    required this.levelsDone,
    required this.levelsTotal,
    required this.stars,
    required this.points,
    this.title = 'Sílabo Mágico',
    super.key,
  });

  final Player player;
  final int levelsDone;
  final int levelsTotal;
  final int stars;
  final int points;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            AppCircleButton(
              icon: Icons.home_rounded,
              label: 'Elegir materia',
              color: Tokens.white,
              onTap: () => context.go('/inicio'),
            ),
            const SizedBox(width: Tokens.s8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Tokens.white,
                    fontSize: Tokens.fontDisplay,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(color: Tokens.danger, offset: Offset(0, 3)),
                      Tokens.textShadowSoft,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Tokens.s8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Tokens.s8,
          runSpacing: Tokens.s8,
          children: [
            _Pill(
              semantics: '$levelsDone de $levelsTotal niveles',
              emoji: '📘',
              child: _pillText('$levelsDone/$levelsTotal'),
            ),
            _Pill(
              semantics: estrellasTexto(stars),
              emoji: '⭐',
              child: _RollingNumber(value: stars),
            ),
            _Pill(
              semantics: '$points puntos',
              emoji: '🏆',
              child: _RollingNumber(value: points),
            ),
          ],
        ),
        const SizedBox(height: Tokens.s8),
        // Tocar el nombre abre "¿Quién juega?" para cambiar de jugador.
        Semantics(
          button: true,
          label: 'Cambiar de jugador. Juega ${player.name}',
          excludeSemantics: true,
          onTap: () => context.go('/players'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.go('/players'),
            // Objetivo táctil mínimo de la app (64 dp), contenido centrado.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Tokens.minTouch),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    avatarEmoji(player.avatar),
                    style: const TextStyle(fontSize: Tokens.fontHeading),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '¡Hola, ${player.name}!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: Tokens.fontBody,
                        fontWeight: FontWeight.bold,
                        color: Tokens.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Widget _pillText(String text) => Text(
  text,
  style: const TextStyle(
    fontWeight: FontWeight.bold,
    fontSize: Tokens.fontSmall,
    color: Tokens.ink,
  ),
);

/// El número "rueda" al cambiar, como en las apps de recompensas.
class _RollingNumber extends StatelessWidget {
  const _RollingNumber({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.toDouble()),
    duration: MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 600),
    builder: (_, v, _) => _pillText(v.round().toString()),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.semantics,
    required this.emoji,
    required this.child,
  });

  final String semantics;
  final String emoji;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semantics,
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Tokens.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          Tokens.shadowSoft,
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: Tokens.fontSmall)),
          const SizedBox(width: 6),
          child,
        ],
      ),
    ),
  );
}
