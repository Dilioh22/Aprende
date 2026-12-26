import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/features/games/cover_card.dart';
import 'package:silabilandia/features/games/game_covers.dart';
import 'package:silabilandia/features/map/map_providers.dart';

Color _color(int i) => Tokens.optionColors[i % Tokens.optionColors.length];

/// Entrada de Juegos: cada juego, Crear y Trazar.
class GamesScreen extends ConsumerStatefulWidget {
  const GamesScreen({super.key});

  @override
  ConsumerState<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends ConsumerState<GamesScreen> {
  void _say(String text) =>
      unawaited(ref.read(speechServiceProvider).speak(text));

  @override
  void initState() {
    super.initState();
    _say(kChooseGame);
  }

  @override
  Widget build(BuildContext context) => CoverGrid(
    title: kChooseGame,
    onBack: () => context.go('/inicio'),
    children: [
      for (final g in Game.values)
        CoverCard(
          title: g.title,
          cover: GameCover(g),
          color: _color(g.index),
          onTap: () {
            _say(g.title);
            context.go('/juegos/${g.name}');
          },
        ),
      CoverCard(
        title: kCreate,
        cover: const CreateCover(),
        color: _color(1),
        onTap: () => context.go('/crear'),
      ),
      CoverCard(
        title: kTrace,
        cover: const TraceCover(),
        color: _color(3),
        onTap: () => unawaited(context.push('/trazar')),
      ),
    ],
  );
}

/// Los niveles de un juego. Todos están abiertos: cada niño entra por donde
/// le toca.
class GameLevelsScreen extends ConsumerWidget {
  const GameLevelsScreen({required this.game, super.key});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(gamesProgressProvider).value ?? const {};
    return CoverGrid(
      title: game.title,
      onBack: () => context.go('/juegos'),
      children: [
        for (final (i, l) in gameLevelsOf(game).indexed)
          CoverCard(
            title: l.label,
            cover: levelArt(l),
            color: _color(i),
            stars: rows[l.id]?.stars ?? 0,
            onTap: () => context.go('/juego/${l.id}'),
          ),
      ],
    );
  }
}
