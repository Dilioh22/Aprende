import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/domain/games/areas.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/math/math_levels.dart';
import 'package:silabilandia/domain/syllable_stats.dart';
import 'package:silabilandia/features/map/map_providers.dart';

/// Lo que muestra el resumen de un jugador (por su id).
final playerLevelsProvider = StreamProvider.autoDispose
    .family<Map<String, LevelProgressRow>, int>(
      (ref, id) =>
          ref.watch(progressRepositoryProvider).watchBook(id, currentBookId),
    );

final playerSyllablesProvider = StreamProvider.autoDispose
    .family<SyllableStats, int>(
      (ref, id) => ref
          .watch(progressRepositoryProvider)
          .watchSyllables(id, currentBookId),
    );

final playerLetterStyleProvider = StreamProvider.autoDispose
    .family<LetterStyle, int>(
      (ref, id) => ref.watch(settingsRepositoryProvider).watchLetterStyle(id),
    );

final playerMathProvider = StreamProvider.autoDispose
    .family<Map<String, LevelProgressRow>, int>(
      (ref, id) =>
          ref.watch(progressRepositoryProvider).watchBook(id, mathBookId),
    );

final playerGamesProvider = StreamProvider.autoDispose
    .family<Map<String, LevelProgressRow>, int>(
      (ref, id) =>
          ref.watch(progressRepositoryProvider).watchBook(id, gamesBookId),
    );

final playerTraceProvider = StreamProvider.autoDispose
    .family<Map<String, LevelProgressRow>, int>(
      (ref, id) =>
          ref.watch(progressRepositoryProvider).watchBook(id, traceBookId),
    );

final playerWorksProvider = StreamProvider.autoDispose.family<List<Work>, int>(
  (ref, id) => ref.watch(worksRepositoryProvider).watch(id),
);

/// Áreas elegidas para el jugador (vacía si no se eligieron).
final playerAreasProvider = StreamProvider.autoDispose.family<List<Area>, int>(
  (ref, id) => ref.watch(settingsRepositoryProvider).watchAreas(id),
);
