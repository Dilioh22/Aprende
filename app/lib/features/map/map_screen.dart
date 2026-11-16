import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/avatars.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_icon.dart';
import 'package:silabilandia/domain/level_status.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/map/level_node.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/map/path_painter.dart';

const _rowHeight = 150.0;
const _xs = [0.5, 0.24, 0.5, 0.76];

const _worldDecor = [
  ['🌳', '🌼', '🦋', '☁️', '🌷'],
  ['⛰️', '🌲', '☁️', '🦅', '🍂'],
  ['🏰', '🌈', '⭐', '☁️', '🎈'],
];

const _worldGradients = [
  [Color(0xFFBFE9FF), Color(0xFFE9FFD6)],
  [Color(0xFFFFE7C2), Color(0xFFFFF3D6)],
  [Color(0xFFE6D9FF), Color(0xFFFFE3F1)],
];

const _worldAccents = [Color(0xFF3A86FF), Color(0xFFF08A24), Color(0xFF8E6BD8)];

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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('¡Completa el nivel anterior para desbloquear este!'),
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
        body: Center(child: Text('No se pudo cargar el mapa: $error')),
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
    _scrollToCurrentOnce();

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
          child: Column(
            children: [
              _Header(player: p, stars: totalStars, points: totalPoints),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    Tokens.s16,
                    Tokens.s8,
                    Tokens.s16,
                    Tokens.s24,
                  ),
                  child: Column(
                    children: [
                      for (final w in b.mundos)
                        _WorldSection(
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
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.player,
    required this.stars,
    required this.points,
  });

  final Player player;
  final int stars;
  final int points;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.s16,
        vertical: Tokens.s8,
      ),
      child: Row(
        children: [
          const LaloMascot(size: 56),
          const SizedBox(width: Tokens.s8),
          Expanded(
            // Tocar el nombre abre "¿Quién juega?" para cambiar de jugador.
            child: Semantics(
              button: true,
              label: 'Cambiar de jugador. Juega ${player.name}',
              excludeSemantics: true,
              onTap: () => context.go('/players'),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.go('/players'),
                child: Row(
                  children: [
                    Text(
                      avatarEmoji(player.avatar),
                      style: const TextStyle(fontSize: 28),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '¡Hola, ${player.name}!',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Tokens.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _Chip(icon: Icons.star_rounded, color: Tokens.accent, value: stars),
          const SizedBox(width: Tokens.s8),
          _Chip(
            icon: Icons.emoji_events_rounded,
            color: Tokens.danger,
            value: points,
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.color, required this.value});

  final IconData icon;
  final Color color;
  final int value;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$value',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Tokens.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(color: Colors.black12, offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 4),
              // El número "rueda" al cambiar, como en las apps de recompensas.
              TweenAnimationBuilder<double>(
                tween: Tween(end: value.toDouble()),
                duration: const Duration(milliseconds: 600),
                builder: (_, v, _) => Text(
                  v.round().toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Tokens.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _WorldSection extends StatelessWidget {
  const _WorldSection({
    required this.world,
    required this.index,
    required this.levels,
    required this.statusById,
    required this.stars,
    required this.imagenes,
    required this.currentKey,
    required this.onLockedTap,
    required this.onOpen,
  });

  final Map<String, String> imagenes;

  final World world;
  final int index;
  final List<Level> levels;
  final Map<String, LevelStatus> statusById;
  final Map<String, int> stars;
  final GlobalKey currentKey;
  final VoidCallback onLockedTap;
  final void Function(Level) onOpen;

  @override
  Widget build(BuildContext context) {
    final i = index % _worldGradients.length;
    final done = levels
        .where((l) => statusById[l.id] == LevelStatus.completed)
        .length;
    var contiguous = 0;
    for (final l in levels) {
      if (statusById[l.id] != LevelStatus.completed) break;
      contiguous++;
    }
    final height = levels.length * _rowHeight + 60;

    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: Tokens.s16),
          padding: const EdgeInsets.all(Tokens.s16),
          decoration: BoxDecoration(
            color: _worldAccents[i],
            borderRadius: BorderRadius.circular(Tokens.radiusL),
            border: Border.all(color: Tokens.white, width: 4),
            boxShadow: const [
              BoxShadow(color: Colors.black26, offset: Offset(0, 5)),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  world.nombre,
                  style: const TextStyle(
                    color: Tokens.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              Text(
                '$done/${levels.length}',
                style: const TextStyle(
                  color: Tokens.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const Icon(Icons.flag_rounded, color: Tokens.white),
            ],
          ),
        ),
        Container(
          height: height,
          margin: const EdgeInsets.only(top: Tokens.s8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Tokens.radiusL),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _worldGradients[i],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final points = [
                for (var j = 0; j < levels.length; j++)
                  Offset(
                    _xs[j % 4] * w,
                    40.0 + j * _rowHeight + LevelNode.circleTop + LevelNode.circle / 2,
                  ),
              ];
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: PathPainter(
                        points: points,
                        doneUpTo: contiguous,
                      ),
                    ),
                  ),
                  for (var j = 0; j < levels.length; j++)
                    Positioned(
                      left: 4 + (j.isEven ? 0 : w - 40),
                      top: 40.0 + j * _rowHeight + 10,
                      child: ExcludeSemantics(
                        child: Text(
                          _worldDecor[i][j % 5],
                          style: TextStyle(fontSize: 26.0 + (j % 3) * 8),
                        ),
                      ),
                    ),
                  for (var j = 0; j < levels.length; j++)
                    Positioned(
                      left: points[j].dx - LevelNode.width / 2,
                      top: 40.0 + j * _rowHeight,
                      child: KeyedSubtree(
                        key: statusById[levels[j].id] == LevelStatus.current
                            ? currentKey
                            : null,
                        child: LevelNode(
                          level: levels[j],
                          status: statusById[levels[j].id]!,
                          stars: stars[levels[j].id] ?? 0,
                          imagePath: imagenes[levelIconWord(levels[j], imagenes)],
                          onLockedTap: onLockedTap,
                          onOpen: () => onOpen(levels[j]),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
