import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/book.dart';

Map<String, dynamic> _nivel({Map<String, dynamic>? figura}) => {
  'orden': 2,
  'id': 'm',
  'mundo': 1,
  'etiqueta': 'M',
  'silabas': <String>[],
  'palabras': <String>[],
  'palabrasConImagen': <String>[],
  'frases': <String>[],
  'color': '#e8505b',
  if (figura != null) 'figura': figura,
};

void main() {
  test('Level lee la figura cuando existe', () {
    final level = Level.fromJson(
      _nivel(
        figura: {
          'nombre': 'Mono',
          'saludo': 'Soy el Mono. Ma, me, mi, mo, mu',
        },
      ),
    );
    expect(level.figura!.nombre, 'Mono');
    expect(level.figura!.saludo, 'Soy el Mono. Ma, me, mi, mo, mu');
  });

  test('Level sin figura la deja nula', () {
    expect(Level.fromJson(_nivel()).figura, isNull);
  });
}
