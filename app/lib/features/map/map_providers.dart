import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/math/math_levels.dart';

/// Id del libro que se muestra (el selector de libros llega en la fase 8).
const currentBookId = 'silabilandia';

/// Jugador en uso (el elegido o el recordado de la última vez). Devuelve null
/// no se eligió ninguno. Con un único jugador se usa ese directamente.
/// jugador se usa ese directamente.
final currentPlayerProvider = FutureProvider<Player?>((ref) async {
  final repo = ref.watch(playerRepositoryProvider);
  final activeId = ref.watch(activePlayerIdProvider);
  if (activeId != null) {
    final p = await repo.byId(activeId);
    if (p != null) return p;
  }
  final saved = await repo.savedActivePlayerId();
  if (saved != null) {
    final p = await repo.byId(saved);
    if (p != null) return p;
  }
  final all = await repo.watchAll().first;
  return all.length == 1 ? all.first : null;
});

/// Progreso del jugador actual en el libro, indexado por id de nivel.
final levelProgressProvider =
    StreamProvider.autoDispose<Map<String, LevelProgressRow>>((ref) async* {
      final player = await ref.watch(currentPlayerProvider.future);
      if (player == null) return;
      yield* ref
          .watch(progressRepositoryProvider)
          .watchBook(player.id, currentBookId);
    });

/// Progreso del jugador actual en Matemáticas (mapa y tablas).
final mathProgressProvider =
    StreamProvider.autoDispose<Map<String, LevelProgressRow>>((ref) async* {
      final player = await ref.watch(currentPlayerProvider.future);
      if (player == null) return;
      yield* ref
          .watch(progressRepositoryProvider)
          .watchBook(player.id, mathBookId);
    });

/// Progreso del jugador actual en Juegos.
final gamesProgressProvider =
    StreamProvider.autoDispose<Map<String, LevelProgressRow>>((ref) async* {
      final player = await ref.watch(currentPlayerProvider.future);
      if (player == null) return;
      yield* ref
          .watch(progressRepositoryProvider)
          .watchBook(player.id, gamesBookId);
    });

/// Lo que el jugador actual ya trazó.
final traceProgressProvider =
    StreamProvider.autoDispose<Map<String, LevelProgressRow>>((ref) async* {
      final player = await ref.watch(currentPlayerProvider.future);
      if (player == null) return;
      yield* ref
          .watch(progressRepositoryProvider)
          .watchBook(player.id, traceBookId);
    });

/// Obras del jugador actual, las más nuevas primero.
final worksProvider = StreamProvider.autoDispose<List<Work>>((ref) async* {
  final player = await ref.watch(currentPlayerProvider.future);
  if (player == null) return;
  yield* ref.watch(worksRepositoryProvider).watch(player.id);
});
