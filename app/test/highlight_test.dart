import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/highlight.dart';

List<(String, bool)> _r(String w, List<String> l) => [
  for (final h in highlightSyllables(w, l)) (h.text, h.hit),
];

void main() {
  const m = ['ma', 'me', 'mi', 'mo', 'mu'];

  test('mamá marca ma y má (sin tildes)', () {
    expect(_r('mamá', m), [('ma', true), ('má', true)]);
  });

  test('amo marca solo mo', () {
    expect(_r('amo', m), [('a', false), ('mo', true)]);
  });

  test('ñ se mantiene distinta de n', () {
    expect(_r('niña', ['ña', 'ñe']), [('ni', false), ('ña', true)]);
  });

  test('mayúsculas no importan', () {
    expect(_r('Mamá', m).first.$2, isTrue);
  });

  test('nivel de una vocal no resalta', () {
    expect(_r('amo', ['a']), [('amo', false)]);
  });

  test('palabra de una sílaba', () {
    expect(_r('sol', ['so', 'sa']), [('sol', false)]);
    expect(_r('mi', m), [('mi', true)]);
  });
}
