import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_tile.dart';

/// Barra fija del mapa con la entrada a la pizarra, los cuentos y las canciones.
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
              child: ExtrasEntry(
                emoji: '🧩',
                label: 'Pizarra',
                color: Tokens.optionColors[1],
                onTap: () => unawaited(context.push('/pizarra')),
              ),
            ),
            const SizedBox(width: Tokens.s8),
            Expanded(
              child: ExtrasEntry(
                emoji: '📖',
                label: 'Cuentos',
                color: Tokens.optionColors[3],
                onTap: () => unawaited(context.push('/cuentos')),
              ),
            ),
            const SizedBox(width: Tokens.s8),
            Expanded(
              child: ExtrasEntry(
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

/// Botón grande de la barra del mapa.
class ExtrasEntry extends StatelessWidget {
  const ExtrasEntry({
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
    super.key,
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
        height: 76,
        padding: const EdgeInsets.all(Tokens.s6),
        alignment: Alignment.center,
        shadow: Tokens.shadowS,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$emoji\n$label',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: Tokens.fontBody,
              fontWeight: FontWeight.bold,
              height: 1.25,
              color: Tokens.onColor(color),
            ),
          ),
        ),
      ),
    ),
  );
}
