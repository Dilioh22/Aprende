import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_icon.dart';
import 'package:silabilandia/domain/level_status.dart';
import 'package:silabilandia/features/extras/extras_bar.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/map/map_header.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/map/sticker_album.dart';
import 'package:silabilandia/features/map/world_section.dart';

const _worldDecor = [
  ['🌳', '🌼', '🦋', '☁️', '🌷'],
  ['⛰️', '🌲', '☁️', '🦅', '🍂'],
  ['🏰', '🌈', '⭐', '☁️', '🎈'],
];

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _currentKey = GlobalKey();
  bool _scrolled = false;

  void _scrollToCurrentOnce() {
    if (_scrolled) return;
    _scrolled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _currentKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      final reduce = MediaQuery.of(ctx).disableAnimations;
      unawaited(
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: reduce ? Duration.zero : const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  void _lockedMessage() {
    unawaited(ref.read(speechServiceProvider).speak(kLockedLevel));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            kLockedLevel,
            style: TextStyle(fontSize: Tokens.fontBody),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final book = ref.watch(bookProvider(currentBookId));
    final player = ref.watch(currentPlayerProvider);
    final progress = ref.watch(levelProgressProvider);

    final error = book.error ?? player.error ?? progress.error;
    if (error != null) {
      return Scaffold(
        body: FriendlyError(
          onRetry: () => ref
            ..invalidate(bookProvider(currentBookId))
            ..invalidate(currentPlayerProvider)
            ..invalidate(levelProgressProvider),
        ),
      );
    }
    // Sin jugador elegido: ir a "¿Quién juega?".
    if (player.hasValue && player.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/players');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final b = book.value;
    final p = player.value;
    final rows = progress.value;
    if (b == null || p == null || rows == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final stars = {for (final e in rows.entries) e.key: e.value.stars};
    final statuses = computeStatuses(b.niveles, stars);
    final statusById = {
      for (var i = 0; i < b.niveles.length; i++) b.niveles[i].id: statuses[i],
    };
    final totalStars = rows.values.fold<int>(0, (s, r) => s + r.stars);
    final totalPoints = rows.values.fold<int>(0, (s, r) => s + r.bestPoints);
    final completed = [
      for (final l in b.niveles)
        if (statusById[l.id] == LevelStatus.completed) l,
    ];
    final completedLevels = completed.length;
    final albumPaths = [
      for (final l in completed) ?b.imagenes[levelIconWord(l, b.imagenes)],
    ];
    _scrollToCurrentOnce();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/inicio');
      },
      child: Scaffold(
        bottomNavigationBar: const ExtrasBar(),
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Tokens.sky, Tokens.skyLight],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                Tokens.s16,
                Tokens.s8,
                Tokens.s16,
                Tokens.s24,
              ),
              child: Column(
                children: [
                  MapHeader(
                    player: p,
                    levelsDone: completedLevels,
                    levelsTotal: b.niveles.length,
                    stars: totalStars,
                    points: totalPoints,
                  ),
                  for (final w in b.mundos)
                    WorldSection(
                      cover: _WorldCover(world: w),
                      decor: _worldDecor[(w.numero - 1) % _worldDecor.length],
                      world: w,
                      index: w.numero - 1,
                      levels: b.nivelesDeMundo(w.numero),
                      statusById: statusById,
                      stars: stars,
                      imagenes: b.imagenes,
                      currentKey: _currentKey,
                      onLockedTap: _lockedMessage,
                      onOpen: (l) => context.push('/level/${l.id}'),
                    ),
                  StickerAlbum(imagePaths: albumPaths),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Portada 3D animada; el dibujo original queda de respaldo.
class _WorldCover extends StatelessWidget {
  const _WorldCover({required this.world});

  final World world;

  @override
  Widget build(BuildContext context) {
    final i = (world.numero - 1) % Tokens.worldGradients.length;
    return Image.asset(
      'assets/brand/mundo${world.numero}.webp',
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Image.asset(
        'assets/brand/mundo${world.numero}.jpg',
        fit: BoxFit.cover,
        // Es cuadrada: se enfoca donde está lo importante
        // (oruga, búho, castillo).
        alignment: Alignment(0, const [0.0, -0.7, -0.5][i]),
        errorBuilder: (_, _, _) => DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: Tokens.worldGradients[i]),
          ),
        ),
      ),
    );
  }
}
