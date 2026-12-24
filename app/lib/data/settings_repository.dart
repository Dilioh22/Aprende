import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/data/db/app_database.dart';

/// Ajustes de cada jugador. Se guardan en `app_prefs` (clave -> valor) para no
/// cambiar el esquema de la base: así no hay migración que ponga en riesgo el
/// progreso guardado.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static String letterStyleKey(int playerId) => 'letterStyle.$playerId';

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
