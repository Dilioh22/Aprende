import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/domain/board_round.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_status.dart';
import 'package:silabilandia/features/board/board_game.dart';
import 'package:silabilandia/features/extras/extras_list.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/word_image.dart';
import 'package:silabilandia/features/map/map_providers.dart';

/// Pizarra: rondas de palabras que se forman arrastrando letras. Salen de los
/// niveles que el niño ya abrió. No da puntos ni estrellas.
class BoardScreen extends ConsumerStatefulWidget {
  const BoardScreen({super.key});

  @override
  ConsumerState<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends ConsumerState<BoardScreen> {
  late final SpeechService _speech;
  List<String>? _words;
  int _done = 0;
  int _round = 0;

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechServiceProvider);
  }

  @override
  void dispose() {
    unawaited(_speech.stop());
    super.dispose();
  }

  void _next() {
    setState(() => _done++);
    if (_done == _words!.length) {
      unawaited(_speech.speak(kCongratulations));
    }
  }

  void _again() => setState(() {
    _words = null;
    _done = 0;
    _round++;
  });

  @override
  Widget build(BuildContext context) {
    final book = ref.watch(bookProvider(currentBookId));
    final progress = ref.watch(levelProgressProvider);
    if ((book.error ?? progress.error) != null) {
      return Scaffold(
        body: FriendlyError(
          onRetry: () => ref
            ..invalidate(bookProvider(currentBookId))
            ..invalidate(levelProgressProvider),
        ),
      );
    }
    final b = book.value;
    final rows = progress.value;
    if (b == null || rows == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final words = _words ??= _choose(b, {
      for (final e in rows.entries) e.key: e.value.stars,
    });
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: Tokens.boardWall,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Tokens.s16,
                  Tokens.s8,
                  Tokens.s16,
                  0,
                ),
                child: Row(
                  children: [
                    const Expanded(child: ExtrasHeader(title: 'Pizarra')),
                    _Stars(done: _done, total: words.length),
                  ],
                ),
              ),
              Expanded(
                child: _done < words.length
                    ? BoardGame(
                        key: ValueKey((_round, _done)),
                        book: b,
                        word: words[_done],
                        guided: _done < kBoardGuidedWords,
                        sayInstruction: _done == 0,
                        speech: _speech,
                        onDone: _next,
                      )
                    : _Finished(book: b, words: words, onAgain: _again),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static List<String> _choose(Book book, Map<String, int> stars) {
    final statuses = computeStatuses(book.niveles, stars);
    return boardWords([
      for (final (i, l) in book.niveles.indexed)
        if (statuses[i] != LevelStatus.locked) l,
    ], Random());
  }
}

/// Una estrella por palabra de la ronda.
class _Stars extends StatelessWidget {
  const _Stars({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$done de $total palabras',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Icon(
            i < done ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 22,
            color: i < done ? Tokens.worldAccents[1] : Tokens.boardWoodDark,
          ),
      ],
    ),
  );
}

/// Fin de la ronda: las palabras que formó, con su dibujo.
class _Finished extends StatelessWidget {
  const _Finished({
    required this.book,
    required this.words,
    required this.onAgain,
  });

  final Book book;
  final List<String> words;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Tokens.s16),
            child: Column(
              children: [
                const Text(
                  '¡$kCongratulations!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: Tokens.fontHeading,
                    fontWeight: FontWeight.bold,
                    color: Tokens.ink,
                  ),
                ),
                const SizedBox(height: Tokens.s16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: Tokens.s12,
                  runSpacing: Tokens.s16,
                  children: [
                    for (final w in words)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          WordImage(
                            book: book,
                            word: w,
                            size: 100,
                            borderWidth: 3,
                          ),
                          const SizedBox(height: Tokens.s4),
                          LetterText(
                            w,
                            style: const TextStyle(
                              fontSize: Tokens.fontTitle,
                              fontWeight: FontWeight.bold,
                              color: Tokens.ink,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      // Fuera del desplazamiento: siempre a la vista.
      Padding(
        padding: const EdgeInsets.all(Tokens.s16),
        child: OptionButton(
          label: 'Otra vez',
          color: Tokens.success,
          onTap: onAgain,
        ),
      ),
    ],
  );
}
