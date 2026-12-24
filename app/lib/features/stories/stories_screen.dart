import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/data/extras_repository.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/story.dart';
import 'package:silabilandia/features/extras/character.dart';
import 'package:silabilandia/features/extras/extras_list.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/word_image.dart';
import 'package:silabilandia/features/map/map_providers.dart';

/// Biblioteca: cada cuento se abre al completar su nivel.
class StoriesScreen extends ConsumerWidget {
  const StoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = ref.watch(bookProvider(currentBookId));
    final stories = ref.watch(storiesProvider(currentBookId));
    final progress = ref.watch(levelProgressProvider);
    if ((book.error ?? stories.error ?? progress.error) != null) {
      return Scaffold(
        body: FriendlyError(
          onRetry: () => ref
            ..invalidate(bookProvider(currentBookId))
            ..invalidate(storiesProvider(currentBookId))
            ..invalidate(levelProgressProvider),
        ),
      );
    }
    final b = book.value;
    final list = stories.value;
    final rows = progress.value;
    if (b == null || list == null || rows == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return ExtrasList(
      title: 'Cuentos',
      items: [
        for (final s in list)
          ExtraItem(
            title: s.titulo,
            picture: _cover(b, s),
            route: '/cuento/${s.id}',
            unlocked: (rows[s.nivel]?.stars ?? 0) > 0,
            lockedHint: 'Completa el nivel ${_levelLabel(b, s.nivel)}',
          ),
      ],
    );
  }

  static String _levelLabel(Book book, String id) =>
      book.niveles.firstWhere((l) => l.id == id).etiqueta;

  static Widget _cover(Book book, Story story) {
    const size = 72.0;
    final page = story.paginas.first;
    return page.figuras.isNotEmpty
        ? Character(book: book, levelId: page.figuras.first, size: size)
        : WordImage(
            book: book,
            word: page.dibujos.first,
            size: size,
            borderWidth: 2,
          );
  }
}
