import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Tokens.accent,
    surface: Tokens.skyLight,
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: Tokens.skyLight,
    fontFamily: 'Nunito',
    textTheme: ThemeData.light().textTheme.apply(
          bodyColor: Tokens.ink,
          displayColor: Tokens.ink,
          fontFamily: 'Nunito',
        ),
  );
}
