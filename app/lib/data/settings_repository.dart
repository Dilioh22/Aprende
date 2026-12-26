import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/domain/games/areas.dart';

/// Ajustes de cada jugador. Se guardan en `app_prefs` (clave -> valor) para no
/// cambiar el esquema de la base: así no hay migración que ponga en riesgo el
/// progreso guardado.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static String letterStyleKey(int playerId) => 'letterStyle.$playerId';

  static String areasKey(int playerId) => 'areas.$playerId';

  /// Áreas en las que se enfoca el jugador (vacía si no se eligieron).
  Stream<List<Area>> watchAreas(int playerId) =>
      (_db.select(_db.appPrefs)..where((t) => t.key.equals(areasKey(playerId))))
          .watchSingleOrNull()
          .map((row) => Area.parse(row?.value));

  Future<void> saveAreas(int playerId, List<Area> areas) => _db
      .into(_db.appPrefs)
      .insertOnConflictUpdate(
        AppPrefsCompanion.insert(
          key: areasKey(playerId),
          value: areas.map((a) => a.name).join(','),
        ),
      );

  /// Tipo de letra del jugador (minúscula si no ha elegido).
  Stream<LetterStyle> watchLetterStyle(int playerId) =>
      (_db.select(_db.appPrefs)
            ..where((t) => t.key.equals(letterStyleKey(playerId))))
          .watchSingleOrNull()
          .map(
            (row) => LetterStyle.values.asNameMap()[row?.value] ??
                LetterStyle.lower,
          );

  Future<void> saveLetterStyle(int playerId, LetterStyle style) =>
      _db.into(_db.appPrefs).insertOnConflictUpdate(
            AppPrefsCompanion.insert(
              key: letterStyleKey(playerId),
              value: style.name,
            ),
          );
}
