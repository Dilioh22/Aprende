import 'package:flutter/foundation.dart';
import 'package:silabilandia/domain/math/math_item.dart';

enum MathOp {
  add('+', 'más'),
  subtract('−', 'menos'),
  multiply('×', 'por'),
  divide('÷', 'entre');

  const MathOp(this.sign, this.word);

  final String sign;
  final String word;

  int apply(int a, int b) => switch (this) {
    add => a + b,
    subtract => a - b,
    multiply => a * b,
    divide => a ~/ b,
  };
}

/// Un ejercicio de Matemáticas.
@immutable
sealed class MathActivity {
  const MathActivity();
}

/// Presenta un número: se tocan los objetos y se cuentan uno por uno.
class MeetNumber extends MathActivity {
  const MeetNumber(this.number, this.item);

  final int number;
  final MathItem item;
}

/// Oye un número y lo toca.
class PickNumber extends MathActivity {
  const PickNumber(this.number, this.options);

  final int number;
  final List<int> options;
}

/// Cuántos hay: de [target] si están mezclados, o de todo si es null.
class CountItems extends MathActivity {
  const CountItems({
    required this.items,
    required this.options,
    this.target,
  });

  final List<MathItem> items;
  final MathItem? target;
  final List<int> options;

  int get answer =>
      target == null ? items.length : items.where((i) => i == target).length;
}

/// Toca justo [number] objetos de [target] entre varios mezclados.
class TakeItems extends MathActivity {
  const TakeItems({
    required this.items,
    required this.target,
    required this.number,
  });

  final List<MathItem> items;
  final MathItem target;
  final int number;
}

/// Toca los números de menor a mayor.
class OrderNumbers extends MathActivity {
  const OrderNumbers(this.numbers);

  /// Desordenados, como se muestran.
  final List<int> numbers;
}

/// Toca el grupo que tiene más.
class MoreItems extends MathActivity {
  const MoreItems({
    required this.left,
    required this.leftCount,
    required this.right,
    required this.rightCount,
  }) : assert(leftCount != rightCount, 'Uno de los grupos debe tener más');

  final MathItem left;
  final int leftCount;
  final MathItem right;
  final int rightCount;
}

/// Una cuenta. Con [help] se ve con objetos desde el principio; sin ella,
/// solo después de un fallo.
class Operation extends MathActivity {
  const Operation({
    required this.op,
    required this.a,
    required this.b,
    required this.item,
    required this.options,
    this.help = true,
  });

  final MathOp op;
  final int a;
  final int b;
  final MathItem item;
  final List<int> options;
  final bool help;

  int get answer => op.apply(a, b);

  /// Con más objetos no caben ni ayudan a contar.
  static const maxDrawn = 30;

  int get drawn => switch (op) {
    MathOp.add => a + b,
    MathOp.multiply => a * b,
    _ => a,
  };

  bool get canDraw => drawn <= maxDrawn;
}
