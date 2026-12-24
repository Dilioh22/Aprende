import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_tile.dart';

/// Barra fija del mapa con la entrada a los cuentos y las canciones.
class ExtrasBar extends StatelessWidget {
  const ExtrasBar({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Tokens.skyLight,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Tokens.s16,
          Tokens.s8,
          Tokens.s16,
          Tokens.s12,
        ),
        child: Row(
          children: [
            Expanded(
              child: _Entry(
                emoji: '📖',
                label: 'Cuentos',
                color: Tokens.optionColors[3],
                onTap: () => unawaited(context.push('/cuentos')),
              ),
            ),
            const SizedBox(width: Tokens.s12),
            Expanded(
              child: _Entry(
                emoji: '🎵',
                label: 'Canciones',
                color: Tokens.optionColors[4],
                onTap: () => unawaited(context.push('/canciones')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: AppTile(
        color: color,
        height: Tokens.minTouch,
        alignment: Alignment.center,
        shadow: Tokens.shadowS,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$emoji $label',
            maxLines: 1,
            style: TextStyle(
              fontSize: Tokens.fontBody,
              fontWeight: FontWeight.bold,
              color: Tokens.onColor(color),
            ),
          ),
        ),
      ),
    ),
  );
}
