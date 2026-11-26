import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/phrases.dart';

Level _nivel(int mundo) => Level(
  orden: 1,
  id: 'x',
  mundo: mundo,
  etiqueta: 'X',
  silabas: const [],
  palabras: const [],
  palabrasConImagen: const [],
  frases: const [],
  color: 0xFF3A86FF,
);

void main() {
  test('closingOf: mismo mundo, otro mundo y último nivel', () {
    expect(closingOf(_nivel(1), _nivel(1)), LevelClosing.none);
    expect(closingOf(_nivel(1), _nivel(2)), LevelClosing.world);
    expect(closingOf(_nivel(3), null), LevelClosing.book);
  });

  test('cada cantidad de estrellas tiene un mensaje distinto', () {
    final mensajes = {for (var s = 1; s <= 3; s++) resultMessage(s)};
    expect(mensajes, hasLength(3));
  });

  test('lo que se dice incluye cuántas estrellas ganó', () {
    expect(resultSpeech(1, LevelClosing.none), contains('una estrella'));
    expect(resultSpeech(2, LevelClosing.none), contains('dos estrellas'));
    expect(resultSpeech(3, LevelClosing.none), contains('tres estrellas'));
  });

  test('cerrar un mundo o el libro cambia lo que se dice', () {
    expect(
      resultSpeech(3, LevelClosing.world),
      isNot(resultSpeech(3, LevelClosing.none)),
    );
    expect(resultSpeech(3, LevelClosing.book), contains('libro'));
    expect(closingMessage(LevelClosing.none), isNull);
    expect(closingMessage(LevelClosing.book), '¡Terminaste el libro!');
    expect(closingMessage(LevelClosing.world), '¡Terminaste este mundo!');
  });

  test('allResultSpeech lista las nueve frases posibles', () {
    expect(allResultSpeech(), hasLength(9));
  });
}
