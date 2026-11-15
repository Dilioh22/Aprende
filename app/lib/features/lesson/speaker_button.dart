import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';

class SpeakerButton extends StatelessWidget {
  const SpeakerButton({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Escuchar otra vez',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: Tokens.minTouch,
        height: Tokens.minTouch,
        decoration: const BoxDecoration(
          color: Tokens.accent,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black26, offset: Offset(0, 4)),
          ],
        ),
        child: const Icon(
          Icons.volume_up_rounded,
          size: 34,
          color: Tokens.ink,
        ),
      ),
    ),
  );
}
