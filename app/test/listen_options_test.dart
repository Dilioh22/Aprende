import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/activity_generator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('"Escucha y toca" da de 3 a 4 opciones que suenan distinto', () async {
    final book = await BookRepository().load('silabilandia');
    final taught = <String>{};
    for (final level in book.niveles) {
      taught.addAll(level.silabas);
      for (var seed = 0; seed < 30; seed++) {
        final list = ActivityGenerator(random: Random(seed))
            .generate(
              level,
              distractorPool: const ['gato', 'sapo', 'casa'],
              allLevels: book.niveles,
            )
            .whereType<SyllableListenActivity>();
        for (final a in list) {
          expect(a.options, contains(a.syllable));
          expect(a.options.length, inInclusiveRange(3, 4), reason: level.id);
          expect(taught, containsAll(a.options), reason: level.id);
          // Las del nivel ya se enseñan juntas; las añadidas no confunden.
          final added = a.options.where((o) => !level.silabas.contains(o));
          for (final o in added) {
            expect(
              a.options.where((x) => soundOf(x) == soundOf(o)),
              hasLength(1),
              reason: '${level.id}: ${a.options}',
            );
          }
        }
      }
    }
  });

  test('soundOf junta las sílabas que se oyen igual', () {
    for (final (a, b) in [
      ('ce', 'se'),
      ('zi', 'ci'),
      ('ge', 'je'),
      ('va', 'ba'),
      ('lla', 'ya'),
      ('ha', 'a'),
      ('que', 'ke'),
    ]) {
      expect(soundOf(a), soundOf(b));
    }
    for (final (a, b) in [
      ('ge', 'gue'),
      ('ce', 'che'),
      ('ce', 'que'),
      ('gi', 'ga'),
    ]) {
      expect(soundOf(a), isNot(soundOf(b)));
    }
  });
}
