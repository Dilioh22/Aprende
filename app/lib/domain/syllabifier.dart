import 'dart:math';

const _vowels = 'aeiouáéíóúü';
const _strong = 'aeoáéó';
const _accentedWeak = 'íú';
const _liquidFirst = 'bcdfgkpt';
const _liquidSecond = 'lr';

class _Unit {
  _Unit(this.text, {required this.isVowel});

  String text;
  final bool isVowel;
}

/// Divide una palabra en sílabas (reglas del español, portadas del prototipo).
///
/// Maneja dígrafos (ch, ll, rr), `qu`/`gu` antes de e/i, diptongos, hiatos y
/// grupos consonánticos inseparables (consonante + l/r).
List<String> syllabify(String word) {
  final w = word.toLowerCase();

  // 1. Tokens: dígrafos y letras sueltas.
  final tokens = <_Unit>[];
  var i = 0;
  while (i < w.length) {
    final c = w[i];
    final d = w.substring(i, min(i + 2, w.length));
    final next = i + 2 < w.length ? w[i + 2] : '-';
    if (d == 'ch' || d == 'll' || d == 'rr') {
      tokens.add(_Unit(d, isVowel: false));
      i += 2;
    } else if ((d == 'qu' || d == 'gu') && 'eiéí'.contains(next)) {
      tokens.add(_Unit(d, isVowel: false));
      i += 2;
    } else {
      tokens.add(_Unit(c, isVowel: _vowels.contains(c)));
      i++;
    }
  }

  // 2. Núcleos: une vocales contiguas salvo hiato.
  final units = <_Unit>[];
  for (final t in tokens) {
    final last = units.isEmpty ? null : units.last;
    if (t.isVowel && last != null && last.isVowel) {
      final p = last.text[last.text.length - 1];
      final hiatus = (_strong.contains(p) && _strong.contains(t.text)) ||
          _accentedWeak.contains(p) ||
          _accentedWeak.contains(t.text);
      if (hiatus) {
        units.add(_Unit(t.text, isVowel: true));
      } else {
        last.text += t.text;
      }
    } else {
      units.add(_Unit(t.text, isVowel: t.isVowel));
    }
  }

  final nuclei = [
    for (var k = 0; k < units.length; k++)
      if (units[k].isVowel) k,
  ];
  if (nuclei.length < 2) return [w];

  bool inseparable(String a, String b) =>
      a.length == 1 &&
      b.length == 1 &&
      _liquidFirst.contains(a) &&
      _liquidSecond.contains(b);

  // 3. Puntos de corte entre núcleos consecutivos.
  final cuts = <int>[];
  for (var k = 0; k < nuclei.length - 1; k++) {
    final from = nuclei[k];
    final to = nuclei[k + 1];
    final cs = units.sublist(from + 1, to).map((u) => u.text).toList();
    final int cut;
    if (to == from + 1) {
      cut = to; // hiato
    } else if (cs.length == 1) {
      cut = from + 1;
    } else if (cs.length == 2) {
      cut = inseparable(cs[0], cs[1]) ? from + 1 : from + 2;
    } else if (cs.length == 3) {
      cut = inseparable(cs[1], cs[2]) ? from + 2 : from + 3;
    } else {
      cut = from + 3;
    }
    cuts.add(cut);
  }

  String join(int a, int b) => units.sublist(a, b).map((u) => u.text).join();

  final out = <String>[];
  var start = 0;
  for (final cut in cuts) {
    out.add(join(start, cut));
    start = cut;
  }
  out.add(join(start, units.length));
  return out;
}
