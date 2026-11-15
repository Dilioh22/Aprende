import 'dart:math';

import 'package:drift/drift.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/domain/scoring.dart';

class ProgressRepository {
  ProgressRepository(this._db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// Guarda el resultado de un nivel conservando lo mejor de cada intento.
  Future<void> recordLevelResult({
    required int playerId,
    required String bookId,
    required String levelId,
    required LevelResult result,
  }) =>
      _db.transaction(() async {
        final existing = await (_db.select(_db.levelProgress)
              ..where(
                (t) =>
                    t.playerId.equals(playerId) &
                    t.bookId.equals(bookId) &
                    t.levelId.equals(levelId),
              ))
            .getSingleOrNull();

        if (existing == null) {
          await _db.into(_db.levelProgress).insert(
                LevelProgressCompanion.insert(
                  playerId: playerId,
                  bookId: bookId,
                  levelId: levelId,
                  stars: result.stars,
                  bestPoints: result.points,
                  completedAt: _clock(),
                ),
              );
          return;
        }

        await (_db.update(_db.levelProgress)
              ..where(
                (t) =>
                    t.playerId.equals(playerId) &
                    t.bookId.equals(bookId) &
                    t.levelId.equals(levelId),
              ))
            .write(
          LevelProgressCompanion(
            stars: Value(max(existing.stars, result.stars)),
            bestPoints: Value(max(existing.bestPoints, result.points)),
            attempts: Value(existing.attempts + 1),
          ),
        );
      });

  /// Progreso de un jugador en un libro, indexado por id de nivel.
  Stream<Map<String, LevelProgressRow>> watchBook(
    int playerId,
    String bookId,
  ) =>
      (_db.select(_db.levelProgress)
            ..where(
              (t) => t.playerId.equals(playerId) & t.bookId.equals(bookId),
            ))
          .watch()
          .map((rows) => {for (final r in rows) r.levelId: r});

  /// Puntos totales (suma de los mejores de cada nivel).
  Stream<int> watchTotalPoints(int playerId) {
    final sum = _db.levelProgress.bestPoints.sum();
    final q = _db.selectOnly(_db.levelProgress)
      ..addColumns([sum])
      ..where(_db.levelProgress.playerId.equals(playerId));
    return q.watchSingle().map((row) => row.read(sum) ?? 0);
  }

  Future<void> recordAttempt({
    required int playerId,
    required String bookId,
    required String levelId,
    required String activityType,
    required String itemId,
    required bool correct,
    required int millis,
  }) =>
      _db.into(_db.attempts).insert(
            AttemptsCompanion.insert(
              playerId: playerId,
              bookId: bookId,
              levelId: levelId,
              activityType: activityType,
              itemId: itemId,
              correct: correct,
              millis: millis,
              createdAt: Value(_clock()),
            ),
          );

  Future<bool> hasSeenTutorial(int playerId, String activityType) async {
    final row = await (_db.select(_db.tutorialsSeen)
          ..where(
            (t) =>
                t.playerId.equals(playerId) &
                t.activityType.equals(activityType),
          ))
        .getSingleOrNull();
    return row != null;
  }

  Future<void> markTutorialSeen(int playerId, String activityType) =>
      _db.into(_db.tutorialsSeen).insertOnConflictUpdate(
            TutorialsSeenCompanion.insert(
              playerId: playerId,
              activityType: activityType,
            ),
          );
}
