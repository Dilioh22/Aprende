import 'package:silabilandia/domain/math/math_activity.dart';
import 'package:silabilandia/domain/math/math_generator.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/domain/math/math_levels.dart';
import 'package:silabilandia/domain/math/number_words.dart';

// Las frases que se dicen en Matemáticas. Cada frase tiene su audio: al cambiar o
// agregar una, `flutter test test/math_speech_test.dart` avisa cuáles faltan.

const kChooseSubject = '¿Qué quieres aprender hoy?';
const kSpanish = 'Español';
const kMath = 'Matemáticas';
const kChooseTable = 'Elige una tabla';
const kHowManyInAll = '¿Cuántos hay en total?';
const kOrderNumbers = 'Toca los números en orden, del menor al mayor';
const kWhereMore = '¿Dónde hay más?';

/// Presenta un número.
String sayMeet(int n) => n == 0
    ? 'Este es el número cero. No hay nada'
    : 'Este es el número ${numberWord(n)}. Toca y cuenta';

String sayPick(int n) => 'Toca el número ${numberWord(n)}';

String sayHowMany(MathItem? item) => item == null
    ? kHowManyInAll
    : '¿${item.femenino ? 'Cuántas' : 'Cuántos'} ${item.plural} hay?';

String sayTake(MathItem item, int n) => 'Toca ${item.cantidad(n)}';

String sayOperation(MathOp op, int a, int b) =>
    '¿Cuánto es ${numberWord(a)} ${op.word} ${numberWord(b)}?';

/// "dos por tres, seis", como se recitan las tablas.
String sayFact(int a, int b) =>
    '${numberWord(a)} por ${numberWord(b)}, ${numberWord(a * b)}';

String sayTable(int n) => 'La tabla del ${numberWord(n)}';

/// Todas las frases, para comprobar y generar los audios.
Set<String> allMathSpeech() => {
  kChooseSubject,
  kSpanish,
  kMath,
  kChooseTable,
  kHowManyInAll,
  kOrderNumbers,
  kWhereMore,
  for (var n = 0; n <= 100; n++) numberWord(n),
  for (var n = 0; n <= 20; n++) ...[sayMeet(n), sayPick(n)],
  for (final item in MathItem.values) ...[
    sayHowMany(item),
    for (var n = 1; n <= MathGenerator.maxTake; n++) sayTake(item, n),
  ],
  for (final level in mathLevels)
    if (level.topic case final OperationTopic t)
      for (final (a, b) in t.pairs) sayOperation(t.op, a, b),
  for (final a in kTables) ...[
    sayTable(a),
    for (final b in kTables) ...[
      sayFact(a, b),
      sayOperation(MathOp.multiply, a, b),
    ],
  ],
};
