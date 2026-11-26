import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Botón circular con icono: volver, escuchar, repetir, mapa, siguiente.
///
/// Mide al menos [Tokens.minTouch], dice su [label] a los lectores de
/// pantalla como botón y da retroalimentación al pulsar (salpicadura de
/// tinta), salvo que el sistema pida reducir animaciones.
class AppCircleButton extends StatelessWidget {
  const AppCircleButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Tokens.accent,
    this.iconColor,
    this.size = Tokens.minTouch,
    this.iconSize = 34,
    this.borderWidth = 0,
    this.shadow = Tokens.shadowM,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  /// Por defecto, el de mayor contraste con [color] (blanco o tinta).
  final Color? iconColor;
  final double size;
  final double iconSize;
  final double borderWidth;
  final BoxShadow shadow;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final side = size < Tokens.minTouch ? Tokens.minTouch : size;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: borderWidth > 0
              ? Border.all(color: Tokens.white, width: borderWidth)
              : null,
          boxShadow: [shadow],
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          child: InkResponse(
            onTap: onTap,
            containedInkWell: true,
            customBorder: const CircleBorder(),
            splashFactory: reduce ? NoSplash.splashFactory : null,
            child: SizedBox(
              width: side,
              height: side,
              child: Icon(icon, size: iconSize, color: iconColor ?? Tokens.onColor(color)),
            ),
          ),
        ),
      ),
    );
  }
}
