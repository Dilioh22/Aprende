import 'dart:math';

import 'package:silabilandia/domain/math/math_activity.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/domain/math/math_levels.dart';

/// Arma los ejercicios de un nivel de Matemáticas.
class MathGenerator {
  MathGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// Hasta aquí se piden objetos para tocar ("Toca diez patos").
  static const maxTake = 10;

  static const _operationsPerLevel = 7;
  static const _withHelp = 5;

  List<MathActivity> generate(MathLevel level) => switch (level.topic) {
    final NumbersTopic t => _numbers(t),
    final MixedTopic t => _mixed(t.items),
    final OperationTopic t => _operations(t),
  };

  int _between(int from, int to) => from + _random.nextInt(to - from + 1);

  T _any<T>(List<T> from) => from[_random.nextInt(from.length)];

  List<T> _shuffled<T>(Iterable<T> from) => [...from]..shuffle(_random);

  /// [count] tipos de objeto distintos.
  List<MathItem> _kinds(int count, [List<MathItem> from = MathItem.values]) =>
      _shuffled(from).take(count).toList();

  /// La respuesta y otras cercanas, para que haya que contar bien.
  List<int> _options(
    int answer, {
    int min = 0,
    int max = 1000,
    int count = 3,
    List<int> near = const [],
  }) {
    final options = {answer};
    final candidates = [
      ..._shuffled(near),
      ..._shuffled([answer - 1, answer + 1]),
      ..._shuffled([answer - 2, answer + 2]),
      for (var d = 3; d < 6; d++) ...[answer - d, answer + d],
    ];
    for (final c in candidates) {
      if (options.length >= count) break;
      if (c >= min && c <= max) options.add(c);
    }
    return _shuffled(options);
  }

  List<MathActivity> _numbers(NumbersTopic t) {
    PickNumber pick(int n) => PickNumber(
      n,
      _options(n, min: t.from, max: max(t.to, t.from + 3), count: 4),
    );
    if (t.teach.isEmpty) {
      final numbers = _shuffled([for (var n = t.from; n <= t.to; n++) n]);
      final counts = numbers.where((n) => n > 0).toList();
      return [
        pick(numbers[0]),
        _countAll(counts[0], kinds: 1),
        pick(numbers[1]),
        _countAll(max(2, counts[1]), kinds: 2),
        _take(_between(max(1, t.from), min(t.to, maxTake))),
        _countAll(max(2, counts[2]), kinds: 3),
        _order(t.from, t.to),
        pick(numbers[2]),
      ];
    }
    final last = t.teach.last;
    if (last == 0) {
      return [
        MeetNumber(0, _any(MathItem.values)),
        pick(0),
        _countNone(),
        _order(0, 4),
        pick(_between(1, t.to)),
        _countAll(_between(2, t.to), kinds: 2),
        _countNone(),
        _take(_between(3, 6)),
      ];
    }
    return [
      for (final n in t.teach) MeetNumber(n, _any(MathItem.values)),
      for (final n in t.teach) pick(n),
      _countAll(last, kinds: 1),
      _take(min(last, maxTake)),
      if (last >= 2) _countAll(last, kinds: 2),
      if (last >= 3) _order(max(1, last - 4), last),
      if (last >= 2) pick(_between(1, last - 1)),
      _countAll(_any(t.teach), kinds: last >= 3 ? 3 : 1),
    ];
  }

  /// [total] objetos de [kinds] tipos mezclados: se cuentan todos.
  CountItems _countAll(int total, {required int kinds}) {
    final types = _kinds(min(kinds, total));
    return CountItems(
      items: _shuffled([
        ...types,
        for (var i = types.length; i < total; i++) _any(types),
      ]),
      options: _options(total, min: 1),
    );
  }

  /// Se pregunta por algo que no está: la respuesta es cero.
  CountItems _countNone() {
    final kinds = _kinds(3);
    return CountItems(
      items: [for (var i = 0; i < 5; i++) kinds[1 + i % 2]],
      target: kinds[0],
      options: _options(0),
    );
  }

  TakeItems _take(int n, [List<MathItem> from = MathItem.values]) {
    final kinds = _kinds(2, from);
    // Sobran de los que se piden, para que haya que parar a tiempo.
    return TakeItems(
      items: _shuffled([
        for (var i = 0; i < n + 1; i++) kinds[0],
        for (var i = 0; i < (n > 6 ? 3 : 4); i++) kinds[1],
      ]),
      target: kinds[0],
      number: n,
    );
  }

  /// Hasta cinco números seguidos, desordenados.
  OrderNumbers _order(int from, int to) {
    final length = min(5, to - from + 1);
    final start = _between(from, to - length + 1);
    final sorted = [for (var i = 0; i < length; i++) start + i];
    var mixed = _shuffled(sorted);
    if (mixed.first == start) mixed = [...mixed.skip(1), start];
    return OrderNumbers(mixed);
  }

  CountItems _countOf(MathItem target, List<MathItem> others, int n) {
    final rest = others.where((i) => i != target).toList();
    final extra = _between(2, 5);
    return CountItems(
      items: _shuffled([
        for (var i = 0; i < n; i++) target,
        for (var i = 0; i < extra; i++) _any(rest),
      ]),
      target: target,
      options: _options(n, min: 1),
    );
  }

  MoreItems _more(List<MathItem> from) {
    final kinds = _kinds(2, from);
    final few = _between(1, 6);
    final many = few + _between(1, 3);
    final leftWins = _random.nextBool();
    return MoreItems(
      left: kinds[0],
      leftCount: leftWins ? many : few,
      right: kinds[1],
      rightCount: leftWins ? few : many,
    );
  }

  List<MathActivity> _mixed(List<MathItem> all) {
    // Con muchos tipos se eligen tres para no llenar la pantalla.
    List<MathItem> some() => _kinds(min(3, all.length), all);
    CountItems count(int turn, int from, int to) {
      final kinds = some();
      final target = all.length <= 3 ? all[turn % all.length] : kinds[0];
      return _countOf(target, {...kinds, target}.toList(), _between(from, to));
    }

    return [
      count(0, 2, 4),
      count(1, 3, 6),
      _take(_between(2, 4), all),
      _more(all),
      count(2, 4, 8),
      _take(_between(4, 7), all),
      _more(all),
      count(3, 6, 10),
    ];
  }

  List<MathActivity> _operations(OperationTopic t) {
    final pairs = _shuffled(t.pairs);
    if (t.quiz) {
      return [for (final p in pairs) _operation(t.op, p, help: false)];
    }
    // Primero las que se pueden ver con objetos.
    bool drawable((int, int) p) => _operation(t.op, p).canDraw;
    final seen = pairs.where(drawable).take(_withHelp).toList();
    final rest = pairs.where((p) => !seen.contains(p));
    // Una lista corta se repite para completar el nivel.
    final chosen = [
      ...seen,
      ...rest.followedBy(_shuffled(seen)),
    ].take(_operationsPerLevel);
    return [
      for (final (i, p) in chosen.indexed)
        _operation(t.op, p, help: i < _withHelp),
    ];
  }

  Operation _operation(MathOp op, (int, int) pair, {bool help = true}) {
    final (a, b) = pair;
    final answer = op.apply(a, b);
    return Operation(
      op: op,
      a: a,
      b: b,
      item: _any(MathItem.values),
      help: help,
      options: _options(
        answer,
        // En las tablas se confunde con la cuenta de al lado.
        near: op == MathOp.multiply
            ? [a * (b - 1), a * (b + 1), (a + 1) * b]
            : const [],
        min: op == MathOp.subtract ? 0 : 1,
        max: 100,
      ),
    );
  }
}
