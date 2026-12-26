import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/avatars.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/domain/games/areas.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/domain/math/math_speech.dart';
import 'package:silabilandia/features/areas/area_card.dart';
import 'package:silabilandia/features/games/game_covers.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/math/math_cover.dart';
import 'package:silabilandia/features/parents/parents_providers.dart';

/// Entrada de la app: las áreas elegidas, Español, Matemáticas y Juegos.
class SubjectsScreen extends ConsumerStatefulWidget {
  const SubjectsScreen({super.key});

  @override
  ConsumerState<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends ConsumerState<SubjectsScreen> {
  bool _asked = false;

  void _open(String name, String route) {
    unawaited(ref.read(speechServiceProvider).speak(name));
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(currentPlayerProvider);
    if (player.hasError) {
      return Scaffold(
        body: FriendlyError(
          onRetry: () => ref.invalidate(currentPlayerProvider),
        ),
      );
    }
    // Sin jugador elegido: ir a "¿Quién juega?".
    if (player.hasValue && player.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/players');
      });
    }
    final p = player.value;
    if (p == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final areas = ref.watch(playerAreasProvider(p.id)).value ?? const <Area>[];
    if (!_asked) {
      _asked = true;
      unawaited(ref.read(speechServiceProvider).speak(kChooseSubject));
    }
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Tokens.sky, Tokens.skyLight],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Tokens.s16),
              child: Column(
                children: [
                  _player(p.avatar, p.name),
                  const Text(
                    kChooseSubject,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: Tokens.fontHeading,
                      fontWeight: FontWeight.bold,
                      color: Tokens.ink,
                    ),
                  ),
                  const SizedBox(height: Tokens.s16),
                  if (areas.isNotEmpty) ...[
                    _areas(areas),
                    const SizedBox(height: Tokens.s16),
                  ],
                  _SubjectCard(
                    name: kSpanish,
                    color: Tokens.optionColors[2],
                    cover: const MathCover(
                      text: 'A b c',
                      items: [MathItem.pato, MathItem.flor, MathItem.pez],
                      color: Tokens.pink,
                    ),
                    onTap: () => _open(kSpanish, '/'),
                  ),
                  const SizedBox(height: Tokens.s16),
                  _SubjectCard(
                    name: kMath,
                    color: Tokens.blueAction,
                    cover: const MathCover(
                      text: '1 2 3',
                      items: [
                        MathItem.circulo,
                        MathItem.estrella,
                        MathItem.cuadrado,
                      ],
                    ),
                    onTap: () => _open(kMath, '/matematicas'),
                  ),
                  const SizedBox(height: Tokens.s16),
                  _SubjectCard(
                    name: kGames,
                    color: Tokens.optionColors[4],
                    cover: const GamesCover(),
                    onTap: () => _open(kGames, '/juegos'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Lo que un adulto eligió, a un toque. Lo demás sigue debajo.
  Widget _areas(List<Area> areas) => Row(
    children: [
      for (final (i, a) in areas.indexed) ...[
        if (i > 0) const SizedBox(width: Tokens.s8),
        Expanded(
          child: Semantics(
            button: true,
            label: a.title,
            excludeSemantics: true,
            onTap: () => _open(a.title, a.route),
            child: GestureDetector(
              key: ValueKey('inicio-${a.name}'),
              onTap: () => _open(a.title, a.route),
              child: AppCard(
                borderColor: Tokens.white,
                clipBehavior: Clip.antiAlias,
                height: 128,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: AreaCover(a)),
                    Padding(
                      padding: const EdgeInsets.all(Tokens.s6),
                      child: SizedBox(
                        height: 26,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            a.title,
                            style: const TextStyle(
                              fontSize: Tokens.fontSmall,
                              fontWeight: FontWeight.bold,
                              color: Tokens.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );

  Widget _player(String avatar, String name) => Semantics(
    button: true,
    label: 'Cambiar de jugador. Juega $name',
    excludeSemantics: true,
    onTap: () => context.go('/players'),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.go('/players'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Tokens.minTouch),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              avatarEmoji(avatar),
              style: const TextStyle(fontSize: Tokens.fontHeading),
            ),
            const SizedBox(width: Tokens.s6),
            Flexible(
              child: Text(
                '¡Hola, $name!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: Tokens.fontBody,
                  fontWeight: FontWeight.bold,
                  color: Tokens.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({
    required this.name,
    required this.color,
    required this.cover,
    required this.onTap,
  });

  final String name;
  final Color color;
  final Widget cover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: name,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: AppCard(
        color: color,
        borderColor: Tokens.white,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            AspectRatio(aspectRatio: 1.75, child: cover),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Tokens.s8),
              child: Text(
                name,
                style: TextStyle(
                  fontSize: Tokens.fontDisplay,
                  fontWeight: FontWeight.bold,
                  color: Tokens.onColor(color),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
