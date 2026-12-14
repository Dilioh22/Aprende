import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/data/db/app_database.dart';

void main() {
  test('al pasar a la versión 3, el progreso del libro "nacho" se conserva '
      'con el id nuevo', () async {
    final dir = await Directory.systemTemp.createTemp('silabilandia_db');
    final file = File('${dir.path}/db.sqlite');
    addTearDown(() => dir.delete(recursive: true));

    // Base de datos con datos guardados con el id anterior, en versión 2.
    var db = AppDatabase(NativeDatabase(file));
    final playerId = await db
        .into(db.players)
        .insert(PlayersCompanion.insert(name: 'Ana', avatar: 'gato'));
    await db
        .into(db.levelProgress)
        .insert(
          LevelProgressCompanion.insert(
            playerId: playerId,
            bookId: 'nacho',
            levelId: 'm',
            stars: 3,
            bestPoints: 40,
            completedAt: DateTime(2026),
          ),
        );
    await db.customStatement('PRAGMA user_version = 2');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final rows = await db.select(db.levelProgress).get();
    expect(rows.single.bookId, 'silabilandia');
    expect(rows.single.stars, 3);
  });
}
