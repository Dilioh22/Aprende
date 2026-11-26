import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Superficie de una ficha con relieve: base compartida por `OptionButton` y
/// la ficha de "aprender". No es interactiva por sí sola; quien la usa pone el
/// gesto, la semántica y las animaciones.
class AppTile extends StatelessWidget {
  const AppTile({
    required this.color,
    required this.child,
    this.borderColor,
    this.borderWidth = 3,
    this.padding = const EdgeInsets.symmetric(
      horizontal: Tokens.s12,
      vertical: Tokens.s12,
    ),
    this.width,
    this.height,
    this.shadow = Tokens.shadowL,
    this.alignment,
    this.duration = Duration.zero,
    super.key,
  });

  final Color color;
  final Widget child;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final double? width;
  final double? height;
  final BoxShadow shadow;
  final AlignmentGeometry? alignment;

  /// Duración de la transición de color/borde (cero = sin animar).
  final Duration duration;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: duration,
    width: width,
    height: height,
    alignment: alignment,
    constraints: const BoxConstraints(
      minWidth: Tokens.minTouch,
      minHeight: Tokens.minTouch,
    ),
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(Tokens.radiusM),
      border: borderColor == null
          ? null
          : Border.all(color: borderColor!, width: borderWidth),
      boxShadow: [shadow],
    ),
    child: child,
  );
}
