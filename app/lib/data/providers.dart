import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/player_repository.dart';
import 'package:silabilandia/data/progress_repository.dart';

/// Base de datos local única de la app. Se cierra al destruir el contenedor.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final playerRepositoryProvider = Provider<PlayerRepository>(
  (ref) => PlayerRepository(ref.watch(appDatabaseProvider)),
);

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepository(ref.watch(appDatabaseProvider)),
);

/// Todos los jugadores del dispositivo (se actualiza solo).
final playersProvider = StreamProvider<List<Player>>(
  (ref) => ref.watch(playerRepositoryProvider).watchAll(),
);

/// Jugador activo (null = ninguno elegido todavía).
class ActivePlayerNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  /// Elige (o limpia con null) al jugador activo.
  // Los Notifier de Riverpod no admiten setters públicos de `state`.
  // ignore: use_setters_to_change_properties
  void select(int? playerId) => state = playerId;
}

final activePlayerIdProvider =
    NotifierProvider<ActivePlayerNotifier, int?>(ActivePlayerNotifier.new);
