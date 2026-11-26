import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Tarjeta blanca de la app: esquinas redondeadas, sombra de token y borde
/// opcional. Sustituye a los `Container` con `BoxDecoration` repetidos.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.color = Tokens.white,
    this.radius = Tokens.radiusL,
    this.shadow = Tokens.shadowL,
    this.borderColor,
    this.borderWidth = 4,
    this.clipBehavior = Clip.none,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final Color color;
  final double radius;
  final BoxShadow shadow;
  final Color? borderColor;
  final double borderWidth;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    margin: margin,
    padding: padding,
    clipBehavior: clipBehavior,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: borderColor == null
          ? null
          : Border.all(color: borderColor!, width: borderWidth),
      boxShadow: [shadow],
    ),
    child: child,
  );
}
