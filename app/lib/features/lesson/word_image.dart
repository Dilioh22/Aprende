import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:silabilandia/core/figura/palabras_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/domain/book.dart';

/// Dibujo de una palabra: su versión 3D animada si ya la tiene ([palabra3d]),
/// o el original (JPG o SVG). Con "reducir movimiento" queda quieto. No revela la palabra a lectores de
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
          child: LetterText(
            word,
            maxLines: 1,
            style: const TextStyle(fontSize: Tokens.fontDisplay),
          ),
        ),
      ),
    );
    Widget child;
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
    final clip = path == null ? null : palabra3d(path);
    if (clip != null) {
      final original = child;
      child = ColoredBox(
        color: Tokens.fondoDibujo,
        child: Image.asset(
          clip,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => original,
        ),
      );
    }
    return Semantics(
      label: 'Dibujo',
      image: true,
      excludeSemantics: true,
      child: AppCard(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        borderColor: borderColor,
        borderWidth: borderWidth,
        child: child,
      ),
    );
  }
}
