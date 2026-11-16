import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/book.dart';

/// Dibujo de una palabra (JPG o SVG). No revela la palabra a lectores de
/// pantalla: en "imagen → palabra" sería la respuesta.
class WordImage extends StatelessWidget {
  const WordImage({
    required this.book,
    required this.word,
    this.size = 170,
    this.borderColor = Tokens.white,
    this.borderWidth = 5,
    super.key,
  });

  final Book book;
  final String word;
  final double size;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final path = book.imagenes[word];
    // Sin dibujo (o si el asset falta o está dañado) se muestra la palabra:
    // nunca un cuadro en blanco que deje la pregunta sin respuesta.
    Widget fallback() => Center(
      child: Padding(
        padding: const EdgeInsets.all(Tokens.s8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(word, maxLines: 1, style: const TextStyle(fontSize: 32)),
        ),
      ),
    );
    final Widget child;
    if (path == null) {
      child = fallback();
    } else if (path.endsWith('.svg')) {
      child = Padding(
        padding: const EdgeInsets.all(Tokens.s8),
        child: SvgPicture.asset(
          path,
          errorBuilder: (_, _, _) => fallback(),
        ),
      );
    } else {
      child = Image.asset(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback(),
      );
    }
    return Semantics(
      label: 'Dibujo',
      image: true,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Tokens.white,
          borderRadius: BorderRadius.circular(Tokens.radiusL),
          border: Border.all(color: borderColor, width: borderWidth),
          boxShadow: const [
            BoxShadow(color: Colors.black26, offset: Offset(0, 5)),
          ],
        ),
        child: child,
      ),
    );
  }
}
