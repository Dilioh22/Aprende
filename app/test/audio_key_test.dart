import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/audio_key.dart';

void main() {
  test('quita tildes, signos y mayúsculas', () {
    expect(audioKey('¿Cómo se llama?'), 'como_se_llama');
    expect(audioKey('¡Muy bien!'), 'muy_bien');
    expect(audioKey('Felicitaciones'), 'felicitaciones');
    expect(audioKey('mamá'), 'mama');
  });

  test('la eñe no se confunde con la ene', () {
    expect(audioKey('año'), isNot(audioKey('ano')));
    expect(audioKey('araña'), 'aranya');
  });

  test('une palabras con guion bajo y ignora espacios repetidos', () {
    expect(audioKey('  mi   mamá me ama '), 'mi_mama_me_ama');
    expect(
      audioKey('Mira y escucha. Mira el dibujo.'),
      'mira_y_escucha_mira_el_dibujo',
    );
  });

  test('una sílaba con u muda y diéresis', () {
    expect(audioKey('que'), 'que');
    expect(audioKey('pingüino'), 'pinguino');
  });

  test('texto vacío o solo signos da clave vacía', () {
    expect(audioKey(''), '');
    expect(audioKey('¿?'), '');
  });
}
