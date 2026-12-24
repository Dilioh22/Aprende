import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/data/extras_repository.dart';
import 'package:silabilandia/domain/level_status.dart';
import 'package:silabilandia/features/extras/character.dart';
import 'package:silabilandia/features/extras/extras_list.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/map/map_providers.dart';

/// Una canción por mundo; se abre al llegar a ese mundo.
class SongsScreen extends ConsumerWidget {
  const SongsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = ref.watch(bookProvider(currentBookId));
    final songs = ref.watch(songsProvider(currentBookId));
    final progress = ref.watch(levelProgressProvider);
    if ((book.error ?? songs.error ?? progress.error) != null) {
      return Scaffold(
        body: FriendlyError(
          onRetry: () => ref
            ..invalidate(bookProvider(currentBookId))
            ..invalidate(songsProvider(currentBookId))
            ..invalidate(levelProgressProvider),
        ),
      );
    }
    final b = book.value;
    final list = songs.value;
    final rows = progress.value;
    if (b == null || list == null || rows == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final statuses = computeStatuses(b.niveles, {
      for (final e in rows.entries) e.key: e.value.stars,
    });
    final reached = {
      for (final (i, l) in b.niveles.indexed)
        if (statuses[i] != LevelStatus.locked) l.mundo,
    };
    return ExtrasList(
      title: 'Canciones',
      items: [
        for (final s in list)
          ExtraItem(
            title: s.titulo,
            picture: Character(
              book: b,
              levelId: s.versos.first.figura,
              size: 72,
            ),
            route: '/cancion/${s.id}',
            unlocked: reached.contains(s.mundo),
            lockedHint: 'Llega al mundo ${s.mundo}',
          ),
      ],
    );
  }
}
