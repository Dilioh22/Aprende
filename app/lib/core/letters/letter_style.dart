import 'package:flutter/material.dart';

/// Familia de la letra cursiva escolar (assets/fonts, ver pubspec.yaml).
const kCursiveFontFamily = 'Playwrite MX';

/// Tipo de letra con que un niño ve sílabas, palabras y frases. Los botones y
/// las instrucciones no cambian.
enum LetterStyle {
  lower('Minúscula'),
  upper('Mayúscula'),
  cursive('Cursiva');

  const LetterStyle(this.label);

  final String label;

  /// [text] tal como se muestra. Lo que se dice en voz alta no cambia.
  String show(String text) => this == upper ? text.toUpperCase() : text;

  /// [base] con la letra elegida. La cursiva es más ancha y tiene trazos más
  /// largos: se achica para ocupar lo mismo.
  TextStyle style(TextStyle base) => this != cursive
      ? base
      : base.copyWith(
          fontFamily: kCursiveFontFamily,
          // Solo hay un grosor: sin esto el sistema engorda la letra.
          fontWeight: FontWeight.normal,
          fontSize: base.fontSize == null ? null : base.fontSize! * 0.85,
          height: 1.5,
        );
}

/// Da el tipo de letra del jugador a lo que se muestra debajo. Sin él, todo
/// se ve en minúscula.
class LetterStyleScope extends InheritedWidget {
  const LetterStyleScope({
    required this.letterStyle,
    required super.child,
    super.key,
  });

  final LetterStyle letterStyle;

  static LetterStyle of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<LetterStyleScope>()
          ?.letterStyle ??
      LetterStyle.lower;

  @override
  bool updateShouldNotify(LetterStyleScope old) =>
      old.letterStyle != letterStyle;
}

/// Texto que el niño aprende a leer (sílaba, palabra o frase), con el tipo de
/// letra del jugador.
class LetterText extends StatelessWidget {
  const LetterText(
    this.text, {
    required this.style,
    this.maxLines,
    this.softWrap,
    super.key,
  });

  final String text;
  final TextStyle style;
  final int? maxLines;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    final letters = LetterStyleScope.of(context);
    return Text(
      letters.show(text),
      maxLines: maxLines,
      softWrap: softWrap,
      style: letters.style(style),
    );
  }
}
