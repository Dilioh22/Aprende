import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/audio_key.dart';
import 'package:silabilandia/core/speech/audio_speech.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/board_round.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/syllabifier.dart';

void main() {
  late Book book;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    book = await BookRepository().load('silabilandia');
  });

  test('maní se escribe con tilde y se puede armar', () {
    expect(book.niveles.expand((l) => l.palabrasConImagen), contains('maní'));
    expect(fitsBoard('maní'), isTrue);
  });

  test('en cada nivel hay ronda completa, solo con lo ya abierto', () {
    for (var n = 1; n <= book.niveles.length; n++) {
      final open = book.niveles.take(n).toList();
      final words = boardWords(open, Random(n));
      final allowed = {for (final l in open) ...l.palabrasConImagen};
      expect(words.toSet(), hasLength(kBoardWords), reason: open.last.id);
      expect(allowed, containsAll(words));
      expect(words.every(fitsBoard), isTrue);
      expect(
        words.where(open.last.palabrasConImagen.contains).length,
        greaterThanOrEqualTo(2),
        reason: open.last.id,
      );
      final lengths = [for (final w in words) w.length];
      expect(lengths, [...lengths]..sort());
    }
    expect(boardWords(const [], Random(1)), isEmpty);
  });

  test('todas las palabras posibles tienen dibujo, voz y sílabas exactas', () async {
    final index = await loadAudioIndex();
    final words = {
      for (final l in book.niveles) ...l.palabrasConImagen.where(fitsBoard),
    };
    expect(words.length, greaterThan(100));
    for (final w in words) {
      expect(book.imagenes, contains(w));
      expect(index, contains(audioKey(w)), reason: w);
      expect(syllabify(w).join(), w);
    }
  });

  test('las letras de sobra no van en la palabra ni suenan igual', () {
    for (var i = 0; i < 200; i++) {
      final r = Random(i);
      final tiles = boardTiles('vaca', r, extra: 2);
      expect(tiles, hasLength(6));
      'vaca'.split('').forEach(tiles.remove);
      expect(tiles, hasLength(2));
      expect(tiles.toSet().intersection({...'vacbszkqá'.split('')}), isEmpty);
      expect(boardTiles('oso', r).join(), isNot('oso'));
    }
  });
}
