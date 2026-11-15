import 'package:silabilandia/domain/book.dart';

enum LevelStatus { locked, current, completed }

/// Calcula el estado de cada nivel (en el mismo orden de [levels]).
///
/// Un nivel está completado si tiene al menos 1 estrella. El actual es el
/// primero sin completar (según `orden`); los siguientes están bloqueados.
List<LevelStatus> computeStatuses(
  List<Level> levels,
  Map<String, int> starsByLevel,
) {
  final ordered = [...levels]..sort((a, b) => a.orden.compareTo(b.orden));
  final status = <String, LevelStatus>{};
  var currentAssigned = false;
  for (final l in ordered) {
    if ((starsByLevel[l.id] ?? 0) > 0) {
      status[l.id] = LevelStatus.completed;
    } else if (!currentAssigned) {
      status[l.id] = LevelStatus.current;
      currentAssigned = true;
    } else {
      status[l.id] = LevelStatus.locked;
    }
  }
  return [for (final l in levels) status[l.id]!];
}
