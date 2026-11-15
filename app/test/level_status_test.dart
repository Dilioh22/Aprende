import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_status.dart';

Level lv(String id, int orden) => Level(
      orden: orden,
      id: id,
      mundo: 1,
      etiqueta: id,
      silabas: const ['a'],
      palabras: const [],
      palabrasConImagen: const [],
      frases: const [],
      color: 0xFF000000,
    );

void main() {
  final levels = [lv('a', 1), lv('b', 2), lv('c', 3)];

  test('sin progreso: el primero es actual y el resto bloqueado', () {
    expect(
      computeStatuses(levels, const {}),
      [LevelStatus.current, LevelStatus.locked, LevelStatus.locked],
    );
  });

  test('completar el primero desbloquea el segundo', () {
    expect(
      computeStatuses(levels, const {'a': 2}),
      [LevelStatus.completed, LevelStatus.current, LevelStatus.locked],
    );
  });

  test('todos completos: no hay nivel actual', () {
    expect(
      computeStatuses(levels, const {'a': 1, 'b': 3, 'c': 2}),
      everyElement(LevelStatus.completed),
    );
  });

  test('0 estrellas no cuenta como completado', () {
    expect(
      computeStatuses(levels, const {'a': 0}).first,
      LevelStatus.current,
    );
  });

  test('respeta el orden por "orden" aunque la lista venga desordenada', () {
    final shuffled = [lv('c', 3), lv('a', 1), lv('b', 2)];
    final s = computeStatuses(shuffled, const {'a': 1});
    // Resultado en el mismo orden de entrada: c, a, b
    expect(s, [LevelStatus.locked, LevelStatus.completed, LevelStatus.current]);
  });

  test('lista vacía', () {
    expect(computeStatuses(const [], const {}), isEmpty);
  });
}
