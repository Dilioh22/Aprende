import 'package:flutter/material.dart';

/// Decisión de diseño: la app es para niños de 4 a 7 años y tiene UN solo
/// tema (claro, colorido). No sigue el modo oscuro del teléfono: los colores
/// de las actividades están pensados sobre fondos claros.
const ThemeMode kAppThemeMode = ThemeMode.light;

/// Escala de texto del sistema permitida: se respeta la preferencia del
/// adulto, pero acotada para que las fichas y los globos no se desborden.
const double kMinTextScale = 1;
const double kMaxTextScale = 1.4;

/// `MaterialApp.builder`: acota el escalado de texto del sistema.
Widget appBuilder(BuildContext context, Widget? child) => MediaQuery(
  data: MediaQuery.of(context).copyWith(
    textScaler: MediaQuery.textScalerOf(
      context,
    ).clamp(minScaleFactor: kMinTextScale, maxScaleFactor: kMaxTextScale),
  ),
  child: child ?? const SizedBox.shrink(),
);
