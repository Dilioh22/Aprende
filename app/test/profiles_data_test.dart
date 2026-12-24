import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/player_repository.dart';
import 'package:silabilandia/data/progress_repository.dart';
import 'package:silabilandia/data/settings_repository.dart';
import 'package:silabilandia/domain/scoring.dart';
import 'package:silabilandia/domain/syllable_stats.dart';

void main() {
  late AppDatabase db;
  late PlayerRepository players;
  late ProgressRepository progress;
  late SettingsRepository settings;
  const book = 'silabilandia';

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    players = PlayerRepository(db);
    progress = ProgressRepository(db);
    settings = SettingsRepository(db);
  });
  tearDown(() => db.close());

  Future<void> answer(
    int player,
    String syllable, {
    required bool ok,
    String type = 'syllable',
  }) => progress.recordAttempt(
    playerId: player,
    bookId: book,
    levelId: 'm',
    activityType: type,
    itemId: syllable,
    correct: ok,
    millis: 1000,
  );

  test('hasta tres perfiles; al borrar uno hay sitio para otro', () async {
    final ids = [
      for (final n in ['Ana', 'Beto', 'Caro'])
        await players.create(name: n, avatar: 'lalo'),
    ];
    await expectLater(
      players.create(name: 'Dani', avatar: 'lalo'),
      throwsA(isA<TooManyPlayers>()),
    );
    await players.delete(ids[1]);
    await players.create(name: 'Dani', avatar: 'lalo');
    final names = (await players.watchAll().first).map((p) => p.name);
    expect(names, ['Ana', 'Caro', 'Dani']);
  });

  test('si ya había más de tres, se conservan todos', () async {
    for (final n in ['Ana', 'Beto', 'Caro', 'Dani']) {
      await db
          .into(db.players)
          .insert(PlayersCompanion.insert(name: n, avatar: 'lalo'));
    }
    expect(await players.watchAll().first, hasLength(4));
  });

  test('las respuestas de cada niño van aparte y solo cuentan las últimas '
      'cinco', () async {
    final ana = await players.create(name: 'Ana', avatar: 'lalo');
    final beto = await players.create(name: 'Beto', avatar: 'lalo');
    for (final ok in [false, false, false, true, true, true, true]) {
      await answer(ana, 'ma', ok: ok);
    }
    await answer(beto, 'ma', ok: false);
    await answer(beto, 'ma', ok: false, type: 'build');
    // Otras actividades no dicen si reconoce la sílaba.
    await answer(beto, 'me', ok: false, type: 'learn');

    final a = await progress.syllables(ana, book);
    expect(a.recent('ma'), [false, true, true, true, true]);
    expect(a.of('ma'), SyllableMastery.mastered);
    final b = await progress.watchSyllables(beto, book).first;
    expect(b.of('ma'), SyllableMastery.hard);
    expect(b.of('me'), SyllableMastery.unseen);
  });

  test('el tipo de letra es de cada niño y se borra con su perfil', () async {
    final ana = await players.create(name: 'Ana', avatar: 'lalo');
    final beto = await players.create(name: 'Beto', avatar: 'lalo');
    await settings.saveLetterStyle(ana, LetterStyle.cursive);
    expect(await settings.watchLetterStyle(ana).first, LetterStyle.cursive);
    expect(await settings.watchLetterStyle(beto).first, LetterStyle.lower);
    await progress.recordLevelResult(
      playerId: beto,
      bookId: book,
      levelId: 'm',
      result: const LevelResult(stars: 3, points: 90, mistakes: 0),
    );
    await answer(ana, 'ma', ok: true);

    await players.delete(ana);
    expect(await db.select(db.appPrefs).get(), isEmpty);
    expect(await db.select(db.attempts).get(), isEmpty);
    // Lo del otro niño sigue.
    expect((await progress.watchBook(beto, book).first)['m']?.stars, 3);
  });
}
