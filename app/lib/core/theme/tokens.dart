import 'package:flutter/material.dart';

/// Tokens de diseño tomados del prototipo HTML.
abstract final class Tokens {
  // Color
  static const sky = Color(0xFF8FD3FF);
  static const skyLight = Color(0xFFD4F1FF);
  static const grass = Color(0xFF6CC24A);
  static const grassLight = Color(0xFF9BE37A);
  static const accent = Color(0xFFFFB703);
  static const ink = Color(0xFF3B2F2F);
  /// Rojo de error, más oscuro que `optionColors[2]` para no confundirse con
  /// una opción normal.
  static const danger = Color(0xFFC62839);
  static const success = Color(0xFF4CB963);
  static const Color white = Colors.white;
  static const cream = Color(0xFFFFFDF4);
  static const pink = Color(0xFFD6336C);
  static const syllableBlue = Color(0xFF7CC6D6);
  static const dirt = Color(0xFFC99A5B);
  static const sand = Color(0xFFF5DEB3);

  /// Colores de los botones de respuesta (`.opt`), por posición % 5.
  static const optionColors = [
    Color(0xFFFF9F1C),
    Color(0xFF3A86FF),
    Color(0xFFE8505B),
    Color(0xFF2A9D8F),
    Color(0xFF8E6BD8),
  ];

  // Espaciado (escala 4)
  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s16 = 16.0;
  static const s24 = 24.0;

  // Radios
  static const radiusM = 18.0;
  static const radiusL = 24.0;

  // Accesibilidad: objetivo táctil mínimo
  static const minTouch = 64.0;
}
