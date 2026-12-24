import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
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
