import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/activity_generator.dart';
import 'package:silabilandia/domain/memory_pairs.dart';
import 'package:silabilandia/domain/syllabifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<String> pick(List<String> syllables, List<String> words) =>
      pickMemoryPairs(
        syllables: syllables,
        words: words,
      ).map((p) => '$p').toList();

  test('prefiere la palabra que empieza con la sílaba', () {
    expect(pick(['ma', 'to'], ['loma', 'mamá', 'toro']), [
      'ma-mamá',
      'to-toro',
    ]);
  });

  test('descarta dibujos que también llevan la sílaba de otra pareja', () {
    // "tomate" lleva "ma": no puede ser la pareja de "to" junto a "ma".
    expect(pick(['ma', 'to'], ['mano', 'tomate']), hasLength(1));
  });

  test('las vocales solo valen como sonido inicial', () {
    expect(pick(['a', 'o'], ['uva', 'oso', 'aro']), ['a-aro', 'o-oso']);
    expect(pick(['a'], ['uva']), isEmpty);
  });

  test('acepta la sílaba inversa dentro de otra sílaba', () {
    expect(pick(['an', 'on'], ['banco', 'ratón']), ['an-banco', 'on-ratón']);
  });

  test('acepta letras seguidas entre dos sílabas, pero no la c de "ch"', () {
    expect(pick(['ay', 'uz'], ['playa', 'buzo']), ['ay-playa', 'uz-buzo']);
    expect(pick(['ec'], ['flecha']), isEmpty);
  });

  test('en el libro real cada tablero es resoluble y sin ambigüedad', () async {
    final book = await BookRepository().load('silabilandia');
    final pool = book.niveles.expand((l) => l.palabrasConImagen).toList();
    String plain(String s) => s
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u');
    bool carries(String word, String syl) => syl.length == 1
        ? syllabify(word).map(plain).contains(syl)
        : plain(word).contains(syl);

    final without = <String>[];
    for (final l in book.niveles) {
      for (var seed = 0; seed < 5; seed++) {
        final all = ActivityGenerator(random: Random(seed))
            .generate(l, distractorPool: pool)
            .whereType<MemoryActivity>()
            .toList();
        if (all.isEmpty) {
          if (seed == 0) without.add(l.id);
          continue;
        }
        final m = all.single;
        expect(m.pairCount, inInclusiveRange(minMemoryPairs, maxMemoryPairs));
        final syls = m.cards.where((c) => !c.isImage).map((c) => c.spoken);
        final words = m.cards.where((c) => c.isImage).map((c) => c.spoken);
        expect(syls.toSet(), hasLength(m.pairCount), reason: l.id);
        expect(words.toSet(), hasLength(m.pairCount), reason: l.id);
        // Sílabas y dibujos son los del propio nivel.
        expect(l.silabas, containsAll(syls), reason: l.id);
        expect(l.palabrasConImagen, containsAll(words), reason: l.id);
        for (final w in words) {
          expect(
            syls.where((s) => carries(w, s)),
            hasLength(1),
            reason: '${l.id}: $w con $syls',
          );
        }
      }
    }
    expect(without, isEmpty, reason: 'los 45 niveles tienen memoria');
  });
}
