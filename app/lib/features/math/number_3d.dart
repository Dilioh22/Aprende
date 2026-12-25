import 'package:flutter/material.dart';
import 'package:silabilandia/core/letras/letras_3d.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Números y signos en 3D.
class Number3d extends StatelessWidget {
  const Number3d(
    this.text, {
    this.size = Tokens.fontNumber,
    this.color = Tokens.blueAction,
    this.jugada,
    super.key,
  });

  final String text;
  final double size;
  final Color color;
  final Object? jugada;

  @override
  Widget build(BuildContext context) => Letras3d(
    jugada: jugada,
    child: Text(
      text,
      maxLines: 1,
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.bold,
        height: 1.15,
        color: color,
      ),
    ),
  );
}
