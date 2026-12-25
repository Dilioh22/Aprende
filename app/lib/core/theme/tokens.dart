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
  static const danger = Color(0xFFA81C2B);
  static const success = Color(0xFF4CB963);
  static const Color white = Colors.white;
  static const cream = Color(0xFFFFFDF4);

  /// Fondo de los dibujos de palabras en 3D (el mismo de sus clips).
  static const fondoDibujo = Color(0xFFFFF5E0);
  static const pink = Color(0xFFD6336C);
  static const syllableBlue = Color(0xFF7CC6D6);
  static const dirt = Color(0xFFC99A5B);
  static const sand = Color(0xFFF5DEB3);

  // Colores semánticos (antes repetidos por las pantallas)
  /// Borde ámbar claro de las tarjetas de palabra/imagen.
  static const rimAmber = Color(0xFFFFE08A);

  /// Relleno crema-ámbar de huecos y chips.
  static const amberFill = Color(0xFFFFF8DC);

  /// Azul de acción (botones de volver / siguiente).
  static const blueAction = Color(0xFF2F6FE0);
  static const successLight = Color(0xFF6FD882);
  static const gold = Color(0xFFFFC107);
  static const lockedGrey = Color(0xFFB8B8B8);
  static const glowYellow = Color(0xFFFFF3B0);
  static const tracePhrase = Color(0xFFD9D9D9);

  /// Blanco translúcido (estrella sin ganar).
  static const whiteVeil = Color(0x66FFFFFF);

  // Pizarra de formar palabras
  static const boardLight = Color(0xFF3E8A6A);
  static const boardDark = Color(0xFF246048);
  static const boardWood = Color(0xFFD9A15C);
  static const boardWoodDark = Color(0xFF9A6530);
  static const boardWall = [Color(0xFFFFF1D0), Color(0xFFFFDFA8)];
  static const boardTable = [Color(0xFFE9BC7E), Color(0xFFCB9150)];

  /// Letras de la pizarra: vocales y consonantes, cada una con su color.
  static const boardVowel = Color(0xFFFFB02E);
  static const boardConsonant = blueAction;

  // Estados de la ficha de aprender (hecho / error)
  static const learnDoneBg = Color(0xFFCDECCB);
  static const learnDoneInk = Color(0xFF2E7D32);
  static const learnWrongBg = Color(0xFFFFCDD2);
  static const learnWrongBorder = Color(0xFFE53935);
  static const learnWrongInk = Color(0xFFC62828);

  // Escena de "mira" (cielo y pradera)
  static const lookSkyTop = Color(0xFFBFE9FF);
  static const lookSkyBottom = Color(0xFFE8F8FF);
  static const meadowLight = Color(0xFF8FDC6A);

  /// Degradados de fondo de cada mundo (por posición % 3).
  static const worldGradients = [
    [Color(0xFFBFE9FF), Color(0xFFE9FFD6)],
    [Color(0xFFFFE7C2), Color(0xFFFFF3D6)],
    [Color(0xFFE6D9FF), Color(0xFFFFE3F1)],
  ];

  /// Color de acento de cada mundo (por posición % 3).
  static const worldAccents = [
    blueAction,
    Color(0xFFF08A24),
    Color(0xFF7A55C8),
  ];

  // Sombras reutilizables (desplazamiento vertical en px)
  static const shadowS = BoxShadow(color: Colors.black26, offset: Offset(0, 3));
  static const shadowM = BoxShadow(color: Colors.black26, offset: Offset(0, 4));
  static const shadowL = BoxShadow(color: Colors.black26, offset: Offset(0, 5));
  static const shadowXL = BoxShadow(
    color: Colors.black26,
    offset: Offset(0, 8),
  );

  /// Sombra suave de píldoras claras.
  static const shadowSoft = BoxShadow(
    color: Colors.black12,
    offset: Offset(0, 3),
  );

  /// Sombra difusa de tarjetas blancas.
  static const shadowCard = BoxShadow(
    color: Colors.black12,
    blurRadius: 10,
    offset: Offset(0, 4),
  );

  /// Sombra de una ficha mientras se arrastra.
  static const shadowDrag = BoxShadow(
    color: Colors.black38,
    blurRadius: 12,
    offset: Offset(0, 12),
  );

  /// Sombra de los círculos del mapa de niveles.
  static const shadowNode = BoxShadow(
    color: Color(0x40000000),
    offset: Offset(0, 6),
  );

  /// Sombras de texto.
  static const textShadow = Shadow(color: Colors.black38, offset: Offset(0, 2));
  static const textShadowSoft = Shadow(
    color: Colors.black26,
    offset: Offset(0, 5),
    blurRadius: 8,
  );

  /// Colores de los botones de respuesta (`.opt`), por posición % 5.
  static const optionColors = [
    Color(0xFFFF9F1C),
    Color(0xFF2F6FE0),
    Color(0xFFD03A47),
    Color(0xFF1D7F73),
    Color(0xFF7A55C8),
  ];

  // Espaciado (escala 4)
  static const s4 = 4.0;
  static const s6 = 6.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s24 = 24.0;

  // Radios
  static const radiusS = 14.0;
  static const radiusPill = 20.0;
  static const radiusM = 18.0;
  static const radiusL = 24.0;
  static const radiusXL = 30.0;

  // Escala tipográfica: mínimo 18 en todo lo que lee el niño.
  static const fontSmall = 18.0;
  static const fontBody = 20.0;
  static const fontTitle = 24.0;
  static const fontHeading = 28.0;
  static const fontDisplay = 32.0;
  static const fontBig = 40.0;
  static const fontHero = 48.0;

  /// Números de Matemáticas: opciones, cuentas y el que se presenta.
  static const fontNumber = 44.0;
  static const fontNumberHero = 120.0;

  // Accesibilidad: objetivo táctil mínimo
  static const minTouch = 64.0;

  /// Razón de contraste WCAG 2.x entre dos colores opacos.
  static double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    return (la > lb ? la + 0.05 : lb + 0.05) /
        (la > lb ? lb + 0.05 : la + 0.05);
  }

  /// Texto legible sobre [bg]: blanco o tinta, el que más contraste dé.
  static Color onColor(Color bg) =>
      contrast(bg, white) >= contrast(bg, ink) ? white : ink;

  /// Oscurece [c] (conservando el tono) hasta que blanco o tinta lleguen a
  /// 4.5:1 sobre él. Si ya cumple, lo devuelve igual. Sirve para colores que
  /// vienen de los datos del nivel.
  static Color accessibleFill(Color c) {
    var hsl = HSLColor.fromColor(c);
    var out = c;
    while (contrast(out, onColor(out)) < 4.5 && hsl.lightness > 0.05) {
      hsl = hsl.withLightness(hsl.lightness - 0.02);
      out = hsl.toColor();
    }
    return out;
  }
}
