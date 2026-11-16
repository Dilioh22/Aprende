import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Familia tipográfica incluida en la app (assets/fonts, ver pubspec.yaml).
const String kAppFontFamily = 'Nunito';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Tokens.accent,
    surface: Tokens.skyLight,
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: Tokens.skyLight,
    fontFamily: kAppFontFamily,
    textTheme: ThemeData.light().textTheme.apply(
          bodyColor: Tokens.ink,
          displayColor: Tokens.ink,
          fontFamily: kAppFontFamily,
        ),
  );
}
