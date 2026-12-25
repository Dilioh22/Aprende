import 'package:flutter/foundation.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/math/math_activity.dart';
import 'package:silabilandia/domain/math/math_item.dart';

/// Id con el que se guarda el progreso de Matemáticas (aparte del de Español).
const mathBookId = 'matematicas';

/// De qué trata un nivel. El generador arma con esto sus ejercicios.
@immutable
sealed class MathTopic {
  const MathTopic();
}

/// Conocer [teach] y repasar los números de [from] a [to].
class NumbersTopic extends MathTopic {
  const NumbersTopic({
    required this.from,
    required this.to,
    this.teach = const [],
  });

  final int from;
  final int to;
  final List<int> teach;
}

/// Contar objetos mezclados de estos tipos, hasta diez de cada uno.
class MixedTopic extends MathTopic {
  const MixedTopic(this.items);

  final List<MathItem> items;
}

/// Cuentas de [op]: `(a, b)` se eligen al azar de [pairs].
class OperationTopic extends MathTopic {
  const OperationTopic(this.op, this.pairs, {this.quiz = false});

  final MathOp op;
  final List<(int, int)> pairs;

  /// Repaso de una tabla: se preguntan todas, sin objetos.
  final bool quiz;
}

@immutable
class MathLevel {
  const MathLevel({
    required this.id,
    required this.world,
    required this.label,
    required this.topic,
  });

  final String id;
  final int world;
  final String label;
  final MathTopic topic;
}

const List<World> mathWorlds = [
  World(numero: 1, nombre: 'Mundo 1: números del 1 al 5'),
  World(numero: 2, nombre: 'Mundo 2: números hasta el 10'),
  World(numero: 3, nombre: 'Mundo 3: contar figuras y objetos'),
  World(numero: 4, nombre: 'Mundo 4: números hasta el 20'),
  World(numero: 5, nombre: 'Mundo 5: sumar'),
  World(numero: 6, nombre: 'Mundo 6: restar'),
  World(numero: 7, nombre: 'Mundo 7: multiplicar'),
  World(numero: 8, nombre: 'Mundo 8: dividir'),
];

List<int> _range(int from, int to) => [for (var i = from; i <= to; i++) i];

MathLevel _numbers(int world, List<int> teach, int from) => MathLevel(
  id: 'n${teach.join('-')}',
  world: world,
  label: teach.join(' '),
  topic: NumbersTopic(from: from, to: teach.last, teach: teach),
);

MathLevel _review(int world, int from, int to) => MathLevel(
  id: 'repaso$to',
  world: world,
  label: '$from a $to',
  topic: NumbersTopic(from: from, to: to),
);

MathLevel _mixed(String id, List<MathItem> items) => MathLevel(
  id: id,
  world: 3,
  label: id == 'mezcla'
      ? 'todo mezclado'
      : [for (final i in items) i.plural].join(' y '),
  topic: MixedTopic(items),
);

MathLevel _op(
  int world,
  String id,
  String label,
  MathOp op,
  List<(int, int)> pairs,
) => MathLevel(
  id: id,
  world: world,
  label: label,
  topic: OperationTopic(op, pairs),
);

/// Los niveles del mapa, en orden.
final List<MathLevel> mathLevels = [
  for (final n in _range(1, 5)) _numbers(1, [n], 1),
  _review(1, 1, 5),
  for (final n in _range(6, 10)) _numbers(2, [n], 1),
  const MathLevel(
    id: 'n0',
    world: 2,
    label: '0',
    topic: NumbersTopic(from: 0, to: 10, teach: [0]),
  ),
  _review(2, 0, 10),
  _mixed('circulo-cuadrado', [MathItem.circulo, MathItem.cuadrado]),
  _mixed('triangulo-rectangulo', [MathItem.triangulo, MathItem.rectangulo]),
  _mixed('estrella-corazon', [MathItem.estrella, MathItem.corazon]),
  _mixed('manzana-fresa', [MathItem.manzana, MathItem.fresa]),
  _mixed('pato-pez', [MathItem.pato, MathItem.pez, MathItem.flor]),
  _mixed('carro-pelota', [MathItem.carro, MathItem.pelota, MathItem.globo]),
  _mixed('mezcla', MathItem.values),
  for (var n = 11; n < 20; n += 2) _numbers(4, [n, n + 1], 1),
  _review(4, 1, 20),
  for (final b in _range(1, 4))
    _op(5, 'suma$b', '+$b', MathOp.add, [
      for (final a in _range(1, 10 - b)) (a, b),
    ]),
  _op(5, 'suma-10', 'hasta 10', MathOp.add, [
    for (final a in _range(1, 9))
      for (final b in _range(1, 10 - a)) (a, b),
  ]),
  _op(5, 'suma-20', 'hasta 20', MathOp.add, [
    for (final a in _range(2, 10))
      for (final b in _range(11 - a, 10)) (a, b),
  ]),
  for (final b in _range(1, 4))
    _op(6, 'resta$b', '−$b', MathOp.subtract, [
      for (final a in _range(b, 10)) (a, b),
    ]),
  _op(6, 'resta-10', 'hasta 10', MathOp.subtract, [
    for (final a in _range(2, 10))
      for (final b in _range(1, a)) (a, b),
  ]),
  _op(6, 'resta-20', 'hasta 20', MathOp.subtract, [
    for (final a in _range(11, 20))
      for (final b in _range(1, 10)) (a, b),
  ]),
  for (final n in const [2, 3, 4, 5, 10])
    _op(7, 'por$n', '×$n', MathOp.multiply, [
      for (final a in _range(1, 10)) (a, n),
    ]),
  _op(7, 'por-todo', 'todas', MathOp.multiply, [
    for (final a in _range(2, 10))
      for (final b in _range(2, 10)) (a, b),
  ]),
  for (final n in const [2, 3, 4, 5, 10])
    _op(8, 'entre$n', '÷$n', MathOp.divide, [
      for (final q in _range(1, 10)) (q * n, n),
    ]),
  _op(8, 'entre-todo', 'todas', MathOp.divide, [
    for (final b in _range(2, 10))
      for (final q in _range(2, 10)) (q * b, b),
  ]),
];

List<MathLevel> mathLevelsOf(int world) => [
  for (final l in mathLevels)
    if (l.world == world) l,
];

/// Las tablas de multiplicar, que se practican fuera del mapa.
const kTables = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

String tableLevelId(int n) => 'tabla$n';

MathLevel tableLevel(int n) => MathLevel(
  id: tableLevelId(n),
  world: 0,
  label: 'Tabla del $n',
  topic: OperationTopic(MathOp.multiply, [
    for (final b in kTables) (n, b),
  ], quiz: true),
);

/// Nivel del mapa o de las tablas, o null si [id] no existe.
MathLevel? mathLevelById(String id) {
  for (final l in mathLevels) {
    if (l.id == id) return l;
  }
  for (final n in kTables) {
    if (tableLevelId(n) == id) return tableLevel(n);
  }
  return null;
}
