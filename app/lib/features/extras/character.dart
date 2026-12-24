import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';
import 'package:silabilandia/domain/book.dart';

/// Personaje de un nivel en cuentos y canciones. Es el único sitio de estas
/// pantallas que dibuja la figura: para usar la versión 3D basta cambiarlo aquí.
class Character extends StatelessWidget {
  const Character({
    required this.book,
    required this.levelId,
    required this.size,
    this.estado = FiguraEstado.reposo,
    super.key,
  });

  final Book book;
  final String levelId;
  final double size;
  final FiguraEstado estado;

  @override
  Widget build(BuildContext context) {
    final level = book.niveles.where((l) => l.id == levelId).firstOrNull;
    return LevelFigure(
      levelId: levelId,
      estado: estado,
      size: size,
      etiqueta: level?.figura?.nombre ?? 'Personaje',
    );
  }
}
