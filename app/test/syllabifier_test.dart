import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/syllabifier.dart';

void main() {
  group('syllabify', () {
    const cases = <String, List<String>>{
      // Una sola sílaba
      'sol': ['sol'],
      'a': ['a'],
      // Consonante simple entre vocales
      'mamá': ['ma', 'má'],
      'sapo': ['sa', 'po'],
      'paloma': ['pa', 'lo', 'ma'],
      'pelota': ['pe', 'lo', 'ta'],
      'elefante': ['e', 'le', 'fan', 'te'],
      // Dígrafos ch, ll, rr
      'cebolla': ['ce', 'bo', 'lla'],
      'guitarra': ['gui', 'ta', 'rra'],
      'chocolate': ['cho', 'co', 'la', 'te'],
      // qu / gu antes de e, i
      'queso': ['que', 'so'],
      'guerra': ['gue', 'rra'],
      // Grupos consonánticos inseparables (consonante + l/r)
      'blusa': ['blu', 'sa'],
      'cabra': ['ca', 'bra'],
      'tigre': ['ti', 'gre'],
      // Dos consonantes que se separan
      'hormiga': ['hor', 'mi', 'ga'],
      'triste': ['tris', 'te'],
      'campana': ['cam', 'pa', 'na'],
      // Tres y cuatro consonantes
      'instrumento': ['ins', 'tru', 'men', 'to'],
      'abstracto': ['abs', 'trac', 'to'],
      // Diptongos y hiatos
      'aire': ['ai', 're'],
      'ciudad': ['ciu', 'dad'],
      'país': ['pa', 'ís'],
      'leer': ['le', 'er'],
      'maíz': ['ma', 'íz'],
      // Mayúsculas
      'MAMÁ': ['ma', 'má'],
    };

    cases.forEach((word, expected) {
      test('$word -> ${expected.join('-')}', () {
        expect(syllabify(word), expected);
      });
    });

    test('cadena vacía devuelve lista con la cadena vacía', () {
      expect(syllabify(''), ['']);
    });
  });
}
