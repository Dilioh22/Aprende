import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/math/math_activity.dart';
import 'package:silabilandia/domain/math/math_generator.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/domain/math/math_levels.dart';

void main() {
  final all = [...mathLevels, for (final n in kTables) tableLevel(n)];

  test('hay 8 mundos con niveles seguidos y sin ids repetidos', () {
    expect(mathWorlds.map((w) => w.numero), [1, 2, 3, 4, 5, 6, 7, 8]);
    for (final w in mathWorlds) {
      expect(mathLevelsOf(w.numero).length, greaterThanOrEqualTo(5));
    }
    expect(all.map((l) => l.id).toSet().length, all.length);
    final worlds = mathLevels.map((l) => l.world).toList();
    expect(worlds, [...worlds]..sort());
    for (final l in all) {
      expect(mathLevelById(l.id)!.label, l.label);
    }
    expect(mathLevelById('nada'), isNull);
  });

  void check(MathActivity a, String where) {
    void options(List<int> o, int answer, {int count = 3}) {
      expect(o, contains(answer), reason: where);
      expect(o.toSet().length, o.length, reason: where);
      expect(o.length, count, reason: where);
      expect(o.every((n) => n >= 0 && n <= 100), isTrue, reason: '$where $o');
    }

    switch (a) {
      case MeetNumber():
        expect(a.number, inInclusiveRange(0, 20), reason: where);
      case PickNumber():
        options(a.options, a.number, count: 4);
      case CountItems():
        expect(a.items.length, lessThanOrEqualTo(20), reason: where);
        options(a.options, a.answer);
      case TakeItems():
        final there = a.items.where((i) => i == a.target).length;
        expect(there, greaterThan(a.number), reason: where);
        expect(a.number, greaterThan(0), reason: where);
      case OrderNumbers():
        final sorted = [...a.numbers]..sort();
        expect(a.numbers, isNot(sorted), reason: where);
        expect(sorted.last - sorted.first, sorted.length - 1, reason: where);
      case MoreItems():
        expect(a.left, isNot(a.right), reason: where);
        expect(a.leftCount, isNot(a.rightCount), reason: where);
      case Operation():
        options(a.options, a.answer);
        if (a.op == MathOp.divide) expect(a.answer * a.b, a.a, reason: where);
        expect(a.answer, greaterThanOrEqualTo(0), reason: where);
    }
  }

  test('todos los niveles dan ejercicios que se pueden resolver', () {
    for (final level in all) {
      for (var seed = 0; seed < 60; seed++) {
        final list = MathGenerator(random: Random(seed)).generate(level);
        expect(list.length, inInclusiveRange(4, 10), reason: level.id);
        for (final a in list) {
          check(a, '${level.id} semilla $seed ${a.runtimeType}');
        }
      }
    }
  });

  test('los niveles de números enseñan el suyo y no piden otros mayores', () {
    for (final level in mathLevels) {
      final topic = level.topic;
      if (topic is! NumbersTopic || topic.teach.isEmpty) continue;
      final list = MathGenerator(random: Random(1)).generate(level);
      expect(
        list.whereType<MeetNumber>().map((a) => a.number),
        topic.teach,
        reason: level.id,
      );
      for (final a in list.whereType<PickNumber>()) {
        expect(a.number, lessThanOrEqualTo(topic.to), reason: level.id);
      }
    }
  });

  test('practicar una tabla pregunta las diez cuentas, sin objetos', () {
    for (final n in kTables) {
      final list = MathGenerator(
        random: Random(n),
      ).generate(tableLevel(n)).cast<Operation>();
      expect(list.map((o) => o.b).toSet(), kTables.toSet());
      expect(list.every((o) => o.a == n && !o.help), isTrue);
    }
  });

  test('"todo mezclado" usa muchos objetos distintos', () {
    final seen = <MathItem>{
      for (var s = 0; s < 40; s++)
        for (final a in MathGenerator(
          random: Random(s),
        ).generate(mathLevelById('mezcla')!).whereType<CountItems>())
          ...a.items,
    };
    expect(seen, MathItem.values.toSet());
  });
}
