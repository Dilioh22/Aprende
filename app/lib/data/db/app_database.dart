import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Jugadores del dispositivo. Solo alias y avatar: sin datos personales.
class Players extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 20)();
  TextColumn get avatar => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Mejor resultado de un jugador en un nivel de un libro.
@DataClassName('LevelProgressRow')
class LevelProgress extends Table {
  IntColumn get playerId =>
      integer().references(Players, #id, onDelete: KeyAction.cascade)();
  TextColumn get bookId => text()();
  TextColumn get levelId => text()();
  IntColumn get stars => integer()();
  IntColumn get bestPoints => integer()();
  IntColumn get attempts => integer().withDefault(const Constant(1))();
  DateTimeColumn get completedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {playerId, bookId, levelId};
}

/// Historial de respuestas (base del resumen para padres).
class Attempts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get playerId =>
      integer().references(Players, #id, onDelete: KeyAction.cascade)();
  TextColumn get bookId => text()();
  TextColumn get levelId => text()();
  TextColumn get activityType => text()();
  TextColumn get itemId => text()();
  BoolColumn get correct => boolean()();
  IntColumn get millis => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Tutoriales de actividad ya vistos por jugador.
@DataClassName('TutorialSeen')
class TutorialsSeen extends Table {
  IntColumn get playerId =>
      integer().references(Players, #id, onDelete: KeyAction.cascade)();
  TextColumn get activityType => text()();

  @override
  Set<Column<Object>> get primaryKey => {playerId, activityType};
}

/// Ajustes de voz por jugador (aún sin uso; el tipo de letra va en [AppPrefs]).
@DataClassName('PlayerSetting')
class PlayerSettings extends Table {
  IntColumn get playerId =>
      integer().references(Players, #id, onDelete: KeyAction.cascade)();
  RealColumn get volume => real().withDefault(const Constant(1))();
  RealColumn get ttsRate => real().withDefault(const Constant(0.75))();

  @override
  Set<Column<Object>> get primaryKey => {playerId};
}

/// Ajustes de la app (clave -> valor), p. ej. el jugador activo.
@DataClassName('AppPref')
class AppPrefs extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Players,
    LevelProgress,
    Attempts,
    TutorialsSeen,
    PlayerSettings,
    AppPrefs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'silabilandia'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(appPrefs);
      if (from < 3) {
        // El libro 'nacho' pasó a llamarse 'silabilandia': se conserva el
        // progreso guardado con el id anterior.
        for (final table in ['level_progress', 'attempts']) {
          await customStatement(
            "UPDATE $table SET book_id = 'silabilandia' "
            "WHERE book_id = 'nacho'",
          );
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
