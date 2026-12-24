import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/extras_repository.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/syllabifier.dart';

/// Palabritas que se reconocen enteras antes de estudiar su sílaba (las frases
/// de los niveles ya las usan así).
const _aVista = {'el', 'al', 'del', 'un', 'una', 'es', 'en', 'con', 'está'};

/// Nivel en que se aprende cada consonante o grupo inicial.
String _nivelAtaque(String ataque, String vocal) {
  final suave = 'eiéí'.contains(vocal);
  return switch (ataque) {
    'c' when suave => 'ce',
    'g' when suave => 'ge',
    'gu' when suave => 'gu',
    'v' => 'vv',
    'x' => 'xi',
    'rr' => 'r',
    _ => ataque,
  };
}

const _nivelCoda = {
  's': 'es', 'n': 'an', 'r': 'ar', 'l': 'al', 'z': 'ez', //
  'm': 'em', 'y': 'ey', 'x': 'xi', 'c': 'oc',
};

/// Niveles que hay que haber hecho para leer [palabra].
Set<String> nivelesDe(String palabra) {
  final out = <String>{};
  for (final s in syllabify(palabra)) {
    if (s == 'y') continue;
    final m = RegExp(
      r'^(qu|gu(?=[eiéí])|[^aeiouáéíóú]*)([aeiouáéíóú]+)(.*)$',
    ).firstMatch(s)!;
    final ataque = m[1]!;
    if (ataque.isNotEmpty) out.add(_nivelAtaque(ataque, m[2]![0]));
    final coda = m[3]!;
    if (coda.isNotEmpty) out.add(_nivelCoda[coda]!);
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Book book;
  late Map<String, int> orden;

  setUpAll(() async {
    book = await BookRepository().load('silabilandia');
    orden = {for (final l in book.niveles) l.id: l.orden};
  });

  test('nivelesDe separa las sílabas como se enseñan', () {
    expect(nivelesDe('chocolate'), {'ch', 'c', 'l', 't'});
    expect(nivelesDe('guiso'), {'gu', 's'});
    expect(nivelesDe('dragón'), {'dr', 'g', 'an'});
    expect(nivelesDe('rey'), {'r', 'ey'});
  });

  test('cada cuento solo usa sílabas ya aprendidas en su nivel', () async {
    final stories = await ExtrasRepository().stories('silabilandia');
    expect(stories, hasLength(9));
    final errors = <String>[];
    for (final s in stories) {
      final tope = orden[s.nivel]!;
      for (final p in s.paginas) {
        for (final w in p.palabras) {
          final limpia = w.toLowerCase().replaceAll(
            RegExp('[^a-záéíóúüñ]'),
            '',
          );
          if (_aVista.contains(limpia)) continue;
          for (final n in nivelesDe(limpia)) {
            final o = orden[n];
            if (o == null || o > tope) errors.add('${s.id}: $limpia ($n)');
          }
        }
      }
    }
    expect(errors, isEmpty);
  });

  test('las páginas son cortas y sus dibujos y personajes existen', () async {
    final figuras = {
      for (final l in book.niveles)
        if (l.figura != null) l.id,
    };
    final stories = await ExtrasRepository().stories('silabilandia');
    expect(stories.map((s) => s.id).toSet(), hasLength(stories.length));
    for (final s in stories) {
      expect(s.paginas, hasLength(5), reason: s.id);
      for (final p in s.paginas) {
        expect(p.palabras.length, lessThanOrEqualTo(8), reason: p.texto);
        expect(p.figuras.length + p.dibujos.length, greaterThan(0));
        expect(p.figuras.length, lessThanOrEqualTo(3));
        expect(p.dibujos.length, lessThanOrEqualTo(2));
        expect(figuras, containsAll(p.figuras), reason: p.texto);
        expect(book.imagenes.keys, containsAll(p.dibujos), reason: p.texto);
      }
    }
  });

  test('hay una canción por mundo, con la letra en orden y su audio', () async {
    final songs = await ExtrasRepository().songs('silabilandia');
    expect(songs.map((s) => s.mundo), [1, 2, 3]);
    for (final s in songs) {
      final file = File('assets/${s.audio}');
      expect(file.existsSync(), isTrue, reason: s.audio);
      // El APK ya pesa mucho: cada canción, menos de 600 KB.
      expect(file.lengthSync(), lessThan(600 * 1024), reason: s.id);
      var antes = Duration.zero;
      for (final v in s.versos) {
        expect(orden, contains(v.figura));
        for (final silaba in v.palabras.expand((p) => p)) {
          expect(silaba.ini, greaterThanOrEqualTo(antes), reason: s.id);
          expect(silaba.fin, greaterThan(silaba.ini));
          antes = silaba.fin;
        }
      }
    }
  });

  test('versoEn y saltoEn siguen la música', () async {
    final s = (await ExtrasRepository().songs('silabilandia')).first;
    expect(s.versoEn(Duration.zero), 0);
    expect(s.versoEn(s.versos[3].ini), 3);
    expect(s.versoEn(const Duration(minutes: 9)), s.versos.length - 1);
    expect(s.saltoEn(Duration.zero), 0);
    final medio = Duration(milliseconds: 30000 ~/ s.pulso);
    expect(s.saltoEn(medio), closeTo(1, 0.01));
  });
}
