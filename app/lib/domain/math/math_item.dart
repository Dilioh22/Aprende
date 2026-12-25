import 'package:silabilandia/domain/math/number_words.dart';

/// Lo que se cuenta en Matemáticas. Cada uno tiene su hoja 3D en
/// `assets/numeros/<name>.webp` (salen de `tools/gen_figuras_3d/objetos.js`).
enum MathItem {
  circulo('círculo', 'círculos'),
  cuadrado('cuadrado', 'cuadrados'),
  triangulo('triángulo', 'triángulos'),
  rectangulo('rectángulo', 'rectángulos'),
  estrella('estrella', 'estrellas', femenino: true),
  corazon('corazón', 'corazones'),
  manzana('manzana', 'manzanas', femenino: true),
  fresa('fresa', 'fresas', femenino: true),
  pelota('pelota', 'pelotas', femenino: true),
  globo('globo', 'globos'),
  pato('pato', 'patos'),
  pez('pez', 'peces'),
  flor('flor', 'flores', femenino: true),
  carro('carro', 'carros');

  const MathItem(this.singular, this.plural, {this.femenino = false});

  final String singular;
  final String plural;
  final bool femenino;

  String get asset => 'assets/numeros/$name.webp';

  /// "una manzana", "un pato", "tres peces".
  String cantidad(int n) => n == 1
      ? '${femenino ? 'una' : 'un'} $singular'
      : '${numberWord(n)} $plural';
}
