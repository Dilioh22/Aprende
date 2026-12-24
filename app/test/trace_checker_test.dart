import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/features/lesson/trace_checker.dart';
import 'package:silabilandia/features/lesson/trace_cursive.dart';
import 'package:silabilandia/features/lesson/trace_glyphs.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';

typedef Pad = ({double fontSize, List<TraceTarget> targets, Rect text});

/// Copia de una frase por un niño: cada letra sale desplazada, con otro tamaño
/// y con el pulso tembloroso. [wobble] está en em, pero el pulso no empeora con
/// letras más grandes que 90.
List<List<Offset>> childTrace(Pad pad, Random r, double wobble) {
  double noise() => (r.nextDouble() * 2 - 1) * wobble * min(pad.fontSize, 90);
  return [
    for (final t in pad.targets)
      ...() {
        final shift = Offset(noise(), noise());
        final scale = 1 + (r.nextDouble() * 2 - 1) * wobble;
        final center = t.strokes.last.first;
        return [
          for (final s in t.strokes)
            () {
              final phase = r.nextDouble() * 2 * pi;
              final amp = noise() / 2;
              return [
                for (var i = 0; i < s.length; i++)
                  center +
                      (s[i] - center) * scale +
                      shift +
                      Offset(sin(phase + i * 0.7), cos(phase + i * 0.5)) * amp,
              ];
            }(),
        ];
      }(),
  ];
}

/// Garabatos típicos sobre la frase.
Map<String, List<List<Offset>>> scribbles(Pad pad, Random r) {
  final t = pad.text;
  Offset at(double x, double y) =>
      Offset(t.left + t.width * x, t.top + t.height * y);
  final rows = {for (final g in pad.targets) g.line}.toList();
  Rect row(int line) => pad.targets
      .where((g) => g.line == line)
      .expand((g) => g.strokes.expand((s) => s))
      .map((p) => Rect.fromCircle(center: p, radius: 1))
      .reduce((a, b) => a.expandToInclude(b));
  List<Offset> zigzag(Rect b, double step) => [
    for (var i = 0; i * step <= b.width; i++)
      Offset(b.left + i * step, i.isEven ? b.top : b.bottom),
  ];
  return {
    'nada': [],
    'un punto': [
      [t.center],
    ],
    'una raya': [
      [t.centerLeft, t.centerRight],
    ],
    'rayas por renglón': [
      for (final l in rows) [row(l).centerLeft, row(l).centerRight],
    ],
    'subrayado': [
      for (final l in rows) [row(l).bottomLeft, row(l).bottomRight],
    ],
    'dos rayas por renglón': [
      for (final l in rows) ...[
        [row(l).topLeft, row(l).topRight],
        [row(l).bottomLeft, row(l).bottomRight],
      ],
    ],
    for (final step in [0.14, 0.23, 0.36, 0.57])
      'zigzag $step': [
        for (final l in rows) zigzag(row(l), step * pad.fontSize),
      ],
    'zigzag grande': [zigzag(t, 0.45 * pad.fontSize)],
    'círculo': [
      [
        for (var i = 0; i <= 40; i++)
          at(0.5 + 0.5 * cos(i * pi / 20), 0.5 + 0.5 * sin(i * pi / 20)),
      ],
    ],
    'espirales': [
      for (final l in rows)
        [
          for (var i = 0; i <= 400; i++)
            Offset(
              row(l).left +
                  row(l).width * i / 400 +
                  0.27 * pad.fontSize * cos(i * 0.3),
              row(l).center.dy + 0.32 * pad.fontSize * sin(i * 0.3),
            ),
        ],
    ],
    'al azar': [
      [for (var i = 0; i < 40; i++) at(r.nextDouble(), r.nextDouble())],
    ],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final phrases = [
    for (final l
        in (jsonDecode(
                  File(
                    'assets/books/silabilandia/niveles.json',
                  ).readAsStringSync(),
                )
                as Map<String, dynamic>)['niveles']
            as List)
      ...(((l as Map<String, dynamic>)['trazo'] ?? l['silabas']) as List)
          .cast<String>(),
  ];

  setUpAll(() async {
    final loader = FontLoader(kAppFontFamily)
      ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
    await loader.load();
    final cursive = FontLoader(kCursiveFontFamily)
      ..addFont(rootBundle.load('assets/fonts/PlaywriteMX-Regular.ttf'));
    await cursive.load();
  });

  Pad padFor(
    String phrase, {
    double width = 296,
    LetterStyle letters = LetterStyle.lower,
  }) {
    final layout = layoutTracePhrase(
      letters.show(phrase),
      width - 32,
      letters,
    );
    final targets = traceTargets(
      Size(width, 210),
      layout.fontSize,
      layout.lines,
      letters,
    );
    return (
      fontSize: layout.fontSize,
      targets: targets,
      text: targets
          .expand((t) => t.strokes.expand((s) => s))
          .map((p) => Rect.fromCircle(center: p, radius: 1))
          .reduce((a, b) => a.expandToInclude(b)),
    );
  }

  TraceResult check(Pad pad, List<List<Offset>> strokes) => checkTrace(
    targets: pad.targets,
    strokes: strokes,
    fontSize: pad.fontSize,
  );

  test('todas las letras que se trazan tienen línea central y guía', () {
    final letters = phrases.join().replaceAll(' ', '').split('').toSet();
    for (final l in letters) {
      expect(traceGlyphs[l]?.guide, isNotEmpty, reason: l);
      final upper = l.toUpperCase();
      expect(traceGlyphs[upper]?.guide, isNotEmpty, reason: upper);
    }
    // Si falla: repetir tools/gen_trazos/generar.py.
    for (final word in phrases.expand((p) => p.split(' '))) {
      final shape = cursiveWords[word];
      expect(shape?.letters.length, word.length, reason: word);
      for (final (i, _) in shape!.letters) {
        expect(cursiveLetters[i].guide, isNotEmpty, reason: word);
      }
    }
  });

  // Pantalla de teléfono y de tableta.
  for (final (width, letters) in [
    for (final w in [254.0, 700.0])
      for (final l in LetterStyle.values) (w, l),
  ]) {
    test('acepta copias torcidas y temblorosas ($width, ${letters.name})', () {
      for (final p in phrases) {
        final pad = padFor(p, width: width, letters: letters);
        for (final wobble in [0.0, 0.08, 0.12]) {
          final r = check(pad, childTrace(pad, Random(7), wobble));
          expect(r.verdict, TraceVerdict.ok, reason: '$p, pulso $wobble');
        }
      }
    });

    test('rechaza garabatos ($width, ${letters.name})', () {
      final accepted = <String, List<String>>{};
      for (final p in phrases) {
        final pad = padFor(p, width: width, letters: letters);
        scribbles(pad, Random(3)).forEach((name, strokes) {
          final ok = check(pad, strokes).verdict == TraceVerdict.ok;
          accepted.putIfAbsent(name, () => []).addAll([if (ok) p]);
        });
      }
      accepted.forEach((name, list) {
        // Un círculo sobre una sola vocal casi la copia. El resto que cuela
        // (zigzags muy apretados, óvalos sobre dos letras redondas) se tolera
        // en pocos casos antes que ser severos con los niños.
        final doubtful = list.where((p) => p.length > 1).toList();
        final close = name == 'círculo' || name.startsWith('zigzag 0.');
        // En mayúscula y cursiva cuela más el zigzag más apretado, que llena
        // la letra de tinta casi en su dirección.
        final tight = name == 'zigzag 0.14' && letters != LetterStyle.lower;
        final tolerated = tight ? 0.15 : (close ? 0.03 : 0);
        expect(
          doubtful.length,
          lessThanOrEqualTo(phrases.length * tolerated),
          reason: '$name: $doubtful',
        );
      });
    });
  }

  test('vale en cualquier orden y sentido', () {
    final pad = padFor('mi oso me ama');
    final backwards = [
      for (final t in pad.targets.reversed)
        for (final s in t.strokes) s.reversed.toList(),
    ];
    expect(check(pad, backwards).verdict, TraceVerdict.ok);
  });

  test('a medias: dice qué letras faltan', () {
    final pad = padFor('mi oso me ama');
    final half = pad.targets.take(5).toList();
    final r = check(pad, [for (final t in half) ...t.strokes]);
    expect(r.verdict, TraceVerdict.missing);
    expect(r.missing, pad.targets.skip(5));
  });

  test('se perdona olvidar una letra', () {
    final pad = padFor('mi oso me ama');
    final r = check(pad, [for (final t in pad.targets.skip(1)) ...t.strokes]);
    expect(r.verdict, TraceVerdict.ok);
  });
}
