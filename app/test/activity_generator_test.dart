import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/activity_generator.dart';
import 'package:silabilandia/domain/book.dart';

Level level({
  List<String> silabas = const ['ma', 'me', 'mi', 'mo', 'mu'],
  List<String> palabrasConImagen = const [
    'mamá',
    'loma',
    'tomate',
    'gema',
    'mano',
  ],
  List<String> frases = const [
    'mi oso me ama',
    'mamá ama el tomate',
    'amo esa loma',
  ],
  List<String>? trazo,
}) =>
    Level(
      orden: 2,
      id: 'm',
      mundo: 1,
      etiqueta: 'M',
      silabas: silabas,
      palabras: palabrasConImagen,
      palabrasConImagen: palabrasConImagen,
      frases: frases,
      color: 0xFFE8505B,
      trazo: trazo,
    );

const pool = ['gato', 'sapo', 'casa', 'luna', 'mesa'];

List<Activity> gen(Level l, [int seed = 1]) =>
    ActivityGenerator(random: Random(seed)).generate(l, distractorPool: pool);

void main() {
  test('empieza con Mira y Aprende', () {
    final a = gen(level());
    expect(a[0], isA<LookActivity>());
    expect(a[1], isA<LearnActivity>());
  });

  test('genera hasta 4 sílabas, 3 imágenes, 3 armar y 2 frases', () {
    final a = gen(level());
    expect(a.whereType<SyllableListenActivity>(), hasLength(4));
    expect(a.whereType<ImageToWordActivity>(), hasLength(3));
    expect(a.whereType<BuildWordActivity>().length, inInclusiveRange(1, 3));
    expect(a.whereType<OrderSentenceActivity>(), hasLength(2));
  });

  test('repite en voz alta dos sílabas que se acaban de escuchar', () {
    for (var seed = 0; seed < 20; seed++) {
      final a = gen(level(), seed);
      final repeats = a.whereType<RepeatActivity>().toList();
      expect(repeats, hasLength(2));
      expect(
        a.whereType<SyllableListenActivity>().map((x) => x.syllable),
        containsAll(repeats.map((x) => x.syllable)),
      );
      expect(a[a.indexOf(repeats.first) - 1], isA<SyllableListenActivity>());
    }
  });

  test('termina con un trazo: sílaba, con una frase del nivel que la lleve', () {
    for (var seed = 0; seed < 20; seed++) {
      final a = gen(level(), seed);
      expect(a.whereType<TraceActivity>(), hasLength(1));
      final t = a.last as TraceActivity;
      expect(level().silabas, contains(t.text));
      expect(level().frases, contains(t.sentence));
      if (level().frases.any((f) => f.contains(t.text))) {
        expect(t.sentence, contains(t.text));
      }
    }
  });

  test('si el nivel define qué se traza, sale de ahí', () {
    final t = gen(level(trazo: const ['mi plato'])).last as TraceActivity;
    expect(t.text, 'mi plato');
  });

  test('sílaba: opciones contienen la correcta, sin repetir', () {
    for (final act in gen(level()).whereType<SyllableListenActivity>()) {
      expect(act.options, contains(act.syllable));
      expect(act.options.toSet(), hasLength(act.options.length));
      expect(act.options.length, lessThanOrEqualTo(4));
    }
  });

  test('imagen→palabra: 3 opciones, incluye la correcta, sin repetir', () {
    for (final act in gen(level()).whereType<ImageToWordActivity>()) {
      expect(act.options, hasLength(3));
      expect(act.options, contains(act.word));
      expect(act.options.toSet(), hasLength(3));
    }
  });

  test('armar: palabra de 2-3 sílabas y ≤10 letras, sílabas coherentes', () {
    for (final act in gen(level()).whereType<BuildWordActivity>()) {
      expect(act.syllables.length, inInclusiveRange(2, 3));
      expect(act.word.length, lessThanOrEqualTo(10));
      expect(act.syllables.join(), act.word);
    }
  });

  test('nivel sin frases no genera actividades de frase', () {
    final a = gen(level(frases: const []));
    expect(a.whereType<OrderSentenceActivity>(), isEmpty);
    expect((a.last as TraceActivity).sentence, isNull);
  });

  test('nivel de vocales (sin palabras de 2+ sílabas) no falla', () {
    final a = gen(
      level(
        silabas: const ['a', 'e', 'i', 'o', 'u'],
        palabrasConImagen: const ['ojo', 'oso'],
        frases: const [],
      ),
    );
    expect(a.whereType<SyllableListenActivity>(), hasLength(4));
  });

  test('misma semilla produce la misma secuencia', () {
    String sig(List<Activity> l) => l.map((e) => e.toString()).join('|');
    expect(sig(gen(level(), 7)), sig(gen(level(), 7)));
  });
}
