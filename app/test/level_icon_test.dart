import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_icon.dart';

Level _level(List<String> conImagen) => Level(
      orden: 1,
      id: 'n1',
      mundo: 1,
      etiqueta: 'M',
      silabas: const ['ma'],
      palabras: const [],
      palabrasConImagen: conImagen,
      frases: const [],
      color: 0xFF000000,
    );

void main() {
  const imgs = {'mama': 'a/mama.png', 'sapo': 'a/sapo.png'};

  test('devuelve la primera con imagen', () {
    expect(levelIconWord(_level(['mama', 'sapo']), imgs), 'mama');
  });

  test('salta palabras sin imagen', () {
    expect(levelIconWord(_level(['luna', 'sapo']), imgs), 'sapo');
  });

  test('null si ninguna tiene imagen', () {
    expect(levelIconWord(_level(['luna']), imgs), isNull);
  });

  test('lista vacía da null', () {
    expect(levelIconWord(_level([]), imgs), isNull);
  });
}
