const _hasta29 = [
  'cero', 'uno', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', //
  'nueve', 'diez', 'once', 'doce', 'trece', 'catorce', 'quince', 'dieciséis',
  'diecisiete', 'dieciocho', 'diecinueve', 'veinte', 'veintiuno', 'veintidós',
  'veintitrés', 'veinticuatro', 'veinticinco', 'veintiséis', 'veintisiete',
  'veintiocho', 'veintinueve',
];

const _decenas = [
  'treinta', 'cuarenta', 'cincuenta', 'sesenta', 'setenta', 'ochenta', //
  'noventa',
];

/// El número [n] (0 a 100) como se dice: 7 → "siete", 42 → "cuarenta y dos".
String numberWord(int n) {
  RangeError.checkValueInInterval(n, 0, 100, 'n');
  if (n == 100) return 'cien';
  if (n < 30) return _hasta29[n];
  final decena = _decenas[n ~/ 10 - 3];
  return n % 10 == 0 ? decena : '$decena y ${_hasta29[n % 10]}';
}
