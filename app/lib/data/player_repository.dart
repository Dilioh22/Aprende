import 'package:drift/drift.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/settings_repository.dart';
import 'package:silabilandia/data/works_repository.dart';

/// El alias del jugador está vacío o es demasiado largo.
class InvalidPlayerName implements Exception {
  const InvalidPlayerName(this.name);

  final String name;

  @override
  String toString() => 'InvalidPlayerName("$name")';
}

/// Ya hay [PlayerRepository.maxPlayers] jugadores.
class TooManyPlayers implements Exception {
  const TooManyPlayers();
}

class PlayerRepository {
  PlayerRepository(this._db);

  final AppDatabase _db;

  static const maxNameLength = 20;

  /// Perfiles por teléfono. Si ya había más de antes, se conservan todos.
  static const maxPlayers = 3;

  /// Crea un jugador. El nombre es un alias (se recorta y se valida).
  Future<int> create({required String name, required String avatar}) {
    final clean = name.trim();
    if (clean.isEmpty || clean.length > maxNameLength) {
      throw InvalidPlayerName(name);
    }
    return _db.transaction(() async {
      final players = await _db.select(_db.players).get();
      if (players.length >= maxPlayers) throw const TooManyPlayers();
      return _db.into(_db.players).insert(
            PlayersCompanion.insert(name: clean, avatar: avatar),
          );
    });
  }

  Stream<List<Player>> watchAll() => (_db.select(_db.players)
        ..orderBy([
          (p) => OrderingTerm.asc(p.createdAt),
          (p) => OrderingTerm.asc(p.id),
        ]))
      .watch();

  Future<Player?> byId(int id) => (_db.select(_db.players)
        ..where((p) => p.id.equals(id)))
      .getSingleOrNull();

  static const _activeKey = 'activePlayerId';

  /// Jugador que estaba activo la última vez (null si ninguno).
  Future<int?> savedActivePlayerId() async {
    final row = await (_db.select(_db.appPrefs)
          ..where((t) => t.key.equals(_activeKey)))
        .getSingleOrNull();
    return row == null ? null : int.tryParse(row.value);
  }

  /// Recuerda al jugador activo (null lo olvida).
  Future<void> saveActivePlayerId(int? id) async {
    if (id == null) {
      await (_db.delete(_db.appPrefs)..where((t) => t.key.equals(_activeKey)))
          .go();
      return;
    }
    await _db.into(_db.appPrefs).insertOnConflictUpdate(
          AppPrefsCompanion.insert(key: _activeKey, value: '$id'),
        );
  }

  /// Borra al jugador, sus ajustes, sus obras y, en cascada, todo su progreso e
  /// historial.
  Future<void> delete(int id) => _db.transaction(() async {
        await (_db.delete(_db.players)..where((p) => p.id.equals(id))).go();
        await (_db.delete(_db.appPrefs)
              ..where(
                (t) => t.key.isIn([
                  SettingsRepository.letterStyleKey(id),
                  SettingsRepository.areasKey(id),
                  WorksRepository.key(id),
                ]),
              ))
            .go();
      });
}
