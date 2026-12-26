import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/domain/create/work.dart';

/// Ya hay [WorksRepository.maxWorks] obras guardadas.
class TooManyWorks implements Exception {
  const TooManyWorks();
}

/// Obras de cada niño. Solo se guardan en el teléfono, en `app_prefs`.
class WorksRepository {
  WorksRepository(this._db);

  final AppDatabase _db;

  /// Tope por niño: al llegar, hay que borrar una para guardar otra.
  static const maxWorks = 24;

  static String key(int playerId) => 'obras.$playerId';

  SimpleSelectStatement<$AppPrefsTable, AppPref> _row(int playerId) =>
      _db.select(_db.appPrefs)..where((t) => t.key.equals(key(playerId)));

  /// Las más nuevas primero.
  Stream<List<Work>> watch(int playerId) => _row(
    playerId,
  ).watchSingleOrNull().map((r) => Work.parse(r?.value).reversed.toList());

  /// Guarda una obra nueva; [make] recibe su número.
  Future<Work> add(int playerId, Work Function(int id) make) =>
      _db.transaction(() async {
        final all = Work.parse((await _row(playerId).getSingleOrNull())?.value);
        if (all.length >= maxWorks) throw const TooManyWorks();
        final work = make(all.fold(0, (m, w) => max(m, w.id)) + 1);
        await _save(playerId, [...all, work]);
        return work;
      });

  /// Cambia una obra ya guardada.
  Future<void> update(int playerId, Work work) =>
      _change(playerId, (w) => w.id == work.id ? work : w);

  Future<void> delete(int playerId, int workId) =>
      _change(playerId, (w) => w.id == workId ? null : w);

  Future<void> _change(int playerId, Work? Function(Work) change) =>
      _db.transaction(() async {
        final all = Work.parse((await _row(playerId).getSingleOrNull())?.value);
        await _save(playerId, [for (final w in all) ?change(w)]);
      });

  Future<void> _save(int playerId, List<Work> works) => _db
      .into(_db.appPrefs)
      .insertOnConflictUpdate(
        AppPrefsCompanion.insert(
          key: key(playerId),
          value: jsonEncode([for (final w in works) w.toJson()]),
        ),
      );
}
