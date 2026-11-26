import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

/// Dibujo de una palabra que, al tocarlo, dice la palabra en voz alta.
///
/// No revela la palabra a los lectores de pantalla (en "imagen → palabra"
/// sería la respuesta): se anuncia como "Escuchar la palabra".
class WordImageButton extends StatelessWidget {
  const WordImageButton({
    required this.book,
    required this.word,
    required this.onTap,
    this.size = 150,
    super.key,
  });

  final Book book;
  final String word;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: 'Escuchar la palabra',
      excludeSemantics: true,
      onTap: onTap,
      child: Stack(
        children: [
          WordImage(
            book: book,
            word: word,
            size: size,
            borderColor: Tokens.rimAmber,
            borderWidth: 4,
          ),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(Tokens.radiusL),
              child: InkResponse(
                onTap: onTap,
                containedInkWell: true,
                borderRadius: BorderRadius.circular(Tokens.radiusL),
                splashFactory: reduce ? NoSplash.splashFactory : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
