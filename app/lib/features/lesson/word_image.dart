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
    final Widget child;
    if (path == null) {
      child = Center(
        child: Text(word, style: const TextStyle(fontSize: 32)),
      );
    } else if (path.endsWith('.svg')) {
      child = Padding(
        padding: const EdgeInsets.all(Tokens.s8),
        child: SvgPicture.asset(path),
      );
    } else {
      child = Image.asset(path, fit: BoxFit.cover);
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
