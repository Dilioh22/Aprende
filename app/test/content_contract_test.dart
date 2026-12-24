import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/figura/figura_3d.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/activity_generator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  generatorOverRealBook();

  test('el libro cumple el contrato de contenido', () async {
    final book = await BookRepository().load('silabilandia');

    expect(book.mundos, hasLength(3));
    expect(book.niveles, hasLength(45));

    final ids = book.niveles.map((l) => l.id).toSet();
    expect(ids, hasLength(book.niveles.length), reason: 'ids únicos');

    final mundos = book.mundos.map((m) => m.numero).toSet();
    for (final l in book.niveles) {
      expect(mundos, contains(l.mundo), reason: 'mundo válido en ${l.id}');
      expect(l.silabas, isNotEmpty, reason: 'sílabas en ${l.id}');
      for (final w in l.palabrasConImagen) {
        expect(book.imagenes, contains(w), reason: 'imagen mapeada: $w');
      }
    }
  });

  test('trazo corto según el mundo: sílaba, palabra y frase de 2-3 palabras', () async {
    final book = await BookRepository().load('silabilandia');
    for (final l in book.niveles) {
      expect(l.textosTrazo, isNotEmpty, reason: l.id);
      for (final t in l.textosTrazo) {
        final words = t.split(' ').length;
        switch (l.mundo) {
          case 1:
            expect(l.silabas, contains(t), reason: l.id);
          case 2:
            expect(words, 1, reason: t);
            expect(t.length, lessThanOrEqualTo(7), reason: t);
          default:
            expect(words, inInclusiveRange(2, 3), reason: t);
        }
        if (l.mundo > 1) {
          final plain = t.replaceAllMapped(
            RegExp('[áéíóú]'),
            (m) => 'aeiou'['áéíóú'.indexOf(m[0]!)],
          );
          expect(l.silabas.any(plain.contains), isTrue, reason: '${l.id}: $t');
        }
      }
    }
  });

  test('toda imagen mapeada existe como asset', () async {
    final book = await BookRepository().load('silabilandia');
    for (final e in book.imagenes.entries) {
      final data = await rootBundle.load(e.value);
      expect(data.lengthInBytes, greaterThan(0), reason: e.key);
    }
  });

  test('cada figura declarada tiene saludo corto y las 5 capas SVG', () async {
    final book = await BookRepository().load('silabilandia');
    const capas = ['cuerpo', 'cabeza', 'ojos', 'brazo_izq', 'brazo_der'];
    final conFigura = book.niveles.where((l) => l.figura != null).toList();
    expect(conFigura, isNotEmpty);
    for (final l in conFigura) {
      final f = l.figura!;
      expect(f.nombre, isNotEmpty, reason: l.id);
      expect(
        f.saludo.split(RegExp(r'\s+')).length,
        lessThanOrEqualTo(10),
        reason: 'saludo de ${l.id}',
      );
      var total = 0;
      for (final c in capas) {
        final file = File('assets/figuras/${l.id}/$c.svg');
        expect(file.existsSync(), isTrue, reason: file.path);
        total += file.lengthSync();
      }
      expect(total, lessThan(30720), reason: 'peso de ${l.id}');
    }
  });

  test('los 45 niveles tienen personaje 3D', () async {
    final book = await BookRepository().load('silabilandia');
    expect(kNiveles3d, {for (final l in book.niveles) l.id});
  });

  test('cada figura 3D tiene un clip por estado y pesa poco', () {
    for (final id in kNiveles3d) {
      var total = 0;
      for (final e in FiguraEstado.values) {
        final file = File('assets/figuras/$id/${e.name}.webp');
        expect(file.existsSync(), isTrue, reason: file.path);
        total += file.lengthSync();
      }
      expect(total, lessThan(2 * 1024 * 1024), reason: 'peso de $id');
    }
  });
}

void generatorOverRealBook() {
  test('el generador funciona con los 45 niveles reales', () async {
    final book = await BookRepository().load('silabilandia');
    final pool = book.niveles.expand((l) => l.palabrasConImagen).toSet().toList();
    final gen = ActivityGenerator(random: Random(3));
    for (final l in book.niveles) {
      final acts = gen.generate(l, distractorPool: pool);
      expect(acts.length, greaterThanOrEqualTo(3), reason: l.id);
      for (final a in acts.whereType<SyllableListenActivity>()) {
        expect(a.options, contains(a.syllable), reason: l.id);
      }
      for (final a in acts.whereType<BuildWordActivity>()) {
        expect(a.syllables.join(), a.word, reason: l.id);
      }
    }
  });
}
