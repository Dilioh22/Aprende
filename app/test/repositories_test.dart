import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/player_repository.dart';
import 'package:silabilandia/data/progress_repository.dart';
import 'package:silabilandia/domain/scoring.dart';

void main() {
  late AppDatabase db;
  late PlayerRepository players;
  late ProgressRepository progress;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    players = PlayerRepository(db);
    progress = ProgressRepository(db, clock: () => DateTime(2026, 11, 15));
  });

  tearDown(() => db.close());

  const book = 'silabilandia';
  LevelResult res(int stars, int points) =>
      LevelResult(stars: stars, points: points, mistakes: 0);

  group('PlayerRepository', () {
    test('recuerda al jugador activo entre aperturas', () async {
      expect(await players.savedActivePlayerId(), isNull);
      final id = await players.create(name: 'Ana', avatar: 'lalo');
      await players.saveActivePlayerId(id);
      expect(await players.savedActivePlayerId(), id);
      await players.saveActivePlayerId(null);
      expect(await players.savedActivePlayerId(), isNull);
    });

    test('crea jugador recortando el nombre', () async {
      final id = await players.create(name: '  Ana ', avatar: 'lalo');
      final p = await players.byId(id);
      expect(p?.name, 'Ana');
      expect(p?.avatar, 'lalo');
    });

    test('rechaza nombre vacío o demasiado largo', () async {
      expect(
        () => players.create(name: '   ', avatar: 'a'),
        throwsA(isA<InvalidPlayerName>()),
      );
      expect(
        () => players.create(name: 'x' * 21, avatar: 'a'),
        throwsA(isA<InvalidPlayerName>()),
      );
    });

    test('lista jugadores en orden de creación', () async {
      await players.create(name: 'Ana', avatar: 'a');
      await players.create(name: 'Beto', avatar: 'b');
      final list = await players.watchAll().first;
      expect(list.map((p) => p.name), ['Ana', 'Beto']);
    });
  });

  group('ProgressRepository', () {
    test('guarda el primer resultado de un nivel', () async {
      final id = await players.create(name: 'Ana', avatar: 'a');
      await progress.recordLevelResult(
        playerId: id,
        bookId: book,
        levelId: 'm',
        result: res(2, 60),
      );
      final map = await progress.watchBook(id, book).first;
      expect(map['m']?.stars, 2);
      expect(map['m']?.bestPoints, 60);
      expect(map['m']?.attempts, 1);
    });

    test('un intento peor no baja estrellas ni puntos', () async {
      final id = await players.create(name: 'Ana', avatar: 'a');
      await progress.recordLevelResult(
        playerId: id,
        bookId: book,
        levelId: 'm',
        result: res(3, 90),
      );
      await progress.recordLevelResult(
        playerId: id,
        bookId: book,
        levelId: 'm',
        result: res(1, 30),
      );
      final row = (await progress.watchBook(id, book).first)['m']!;
      expect(row.stars, 3);
      expect(row.bestPoints, 90);
      expect(row.attempts, 2);
    });

    test('un intento mejor sube estrellas y puntos', () async {
      final id = await players.create(name: 'Ana', avatar: 'a');
      await progress.recordLevelResult(
        playerId: id,
        bookId: book,
        levelId: 'm',
        result: res(1, 30),
      );
      await progress.recordLevelResult(
        playerId: id,
        bookId: book,
        levelId: 'm',
        result: res(3, 90),
      );
      final row = (await progress.watchBook(id, book).first)['m']!;
      expect(row.stars, 3);
      expect(row.bestPoints, 90);
    });

    test('puntos totales suman los mejores de cada nivel', () async {
      final id = await players.create(name: 'Ana', avatar: 'a');
      for (final e in {'m': 60, 'p': 40}.entries) {
        await progress.recordLevelResult(
          playerId: id,
          bookId: book,
          levelId: e.key,
          result: res(2, e.value),
        );
      }
      expect(await progress.watchTotalPoints(id).first, 100);
    });

    test('sin progreso los puntos son 0', () async {
      final id = await players.create(name: 'Ana', avatar: 'a');
      expect(await progress.watchTotalPoints(id).first, 0);
    });

    test('el progreso está aislado por jugador y por libro', () async {
      final a = await players.create(name: 'Ana', avatar: 'a');
      final b = await players.create(name: 'Beto', avatar: 'b');
      await progress.recordLevelResult(
        playerId: a,
        bookId: book,
        levelId: 'm',
        result: res(3, 90),
      );
      expect(await progress.watchBook(b, book).first, isEmpty);
      expect(await progress.watchBook(a, 'otro').first, isEmpty);
    });

    test('borrar jugador elimina su progreso e historial', () async {
      final id = await players.create(name: 'Ana', avatar: 'a');
      await progress.recordLevelResult(
        playerId: id,
        bookId: book,
        levelId: 'm',
        result: res(3, 90),
      );
      await progress.recordAttempt(
        playerId: id,
        bookId: book,
        levelId: 'm',
        activityType: 'syllable',
        itemId: 'ma',
        correct: true,
        millis: 800,
      );
      await players.delete(id);

      expect(await db.select(db.levelProgress).get(), isEmpty);
      expect(await db.select(db.attempts).get(), isEmpty);
    });

    test('tutorial visto es idempotente', () async {
      final id = await players.create(name: 'Ana', avatar: 'a');
      expect(await progress.hasSeenTutorial(id, 'syllable'), isFalse);
      await progress.markTutorialSeen(id, 'syllable');
      await progress.markTutorialSeen(id, 'syllable');
      expect(await progress.hasSeenTutorial(id, 'syllable'), isTrue);
      expect(await progress.hasSeenTutorial(id, 'build'), isFalse);
    });
  });
}
