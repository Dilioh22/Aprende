import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/mascot/player_mascot.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_icon.dart';
import 'package:silabilandia/domain/level_status.dart';
import 'package:silabilandia/features/extras/extras_bar.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/map/level_node.dart';
import 'package:silabilandia/features/map/map_header.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/map/path_painter.dart';
import 'package:silabilandia/features/map/sticker_album.dart';

const _rowHeight = 150.0;
const _xs = [0.5, 0.24, 0.5, 0.76];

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

    return Scaffold(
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
                StickerAlbum(imagePaths: albumPaths),
              ],
            ),
          ),
        ),
      ),
    );
  }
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

  /// El búho espera junto al nivel actual: a la derecha si el nodo está en la
  /// mitad izquierda, a la izquierda si no. Es decorativo: ni se toca ni se lee.
  Widget _owl(Offset node, double w) {
    const size = 70.0;
    final cx = node.dx + (node.dx < w / 2 ? 0.22 : -0.22) * w;
    return Positioned(
      left: (cx - size / 2).clamp(0.0, w - size),
      top: max(0, node.dy - 30 - size / 2),
      child: const IgnorePointer(
        child: ExcludeSemantics(child: PlayerMascot(size: size)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final i = index % Tokens.worldGradients.length;
    final done = levels
        .where((l) => statusById[l.id] == LevelStatus.completed)
        .length;
    var contiguous = 0;
    for (final l in levels) {
      if (statusById[l.id] != LevelStatus.completed) break;
      contiguous++;
    }
    final height = levels.length * _rowHeight + 60;
    final currentIdx = levels.indexWhere(
      (l) => statusById[l.id] == LevelStatus.current,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: Tokens.s16),
          child: ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Tokens.radiusL),
              child: AspectRatio(
                aspectRatio: 1.4,
                child: Image.asset(
                  // Portada 3D animada; el dibujo original queda de respaldo.
                  'assets/brand/mundo${world.numero}.webp',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Image.asset(
                    'assets/brand/mundo${world.numero}.jpg',
                    fit: BoxFit.cover,
                    // Es cuadrada: se enfoca donde está lo importante
                    // (oruga, búho, castillo).
                    alignment: Alignment(0, const [0.0, -0.7, -0.5][i % 3]),
                    errorBuilder: (_, _, _) => DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: Tokens.worldGradients[i],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        AppCard(
 width: double.infinity,
 margin: const EdgeInsets.only(top: Tokens.s8),
 padding: const EdgeInsets.all(Tokens.s16),
 color: Tokens.worldAccents[i],
 borderColor: Tokens.white,
 child: Row(
            children: [
              Expanded(
                child: Text(
                  world.nombre,
                  style: TextStyle(
                    color: Tokens.onColor(Tokens.worldAccents[i]),
                    fontWeight: FontWeight.bold,
                    fontSize: Tokens.fontSmall,
                  ),
                ),
              ),
              Text(
                '$done/${levels.length}',
                style: TextStyle(
                  color: Tokens.onColor(Tokens.worldAccents[i]),
                  fontWeight: FontWeight.bold,
                  fontSize: Tokens.fontSmall,
                ),
              ),
              Icon(
 Icons.flag_rounded,
 color: Tokens.onColor(Tokens.worldAccents[i]),
 ),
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
              colors: Tokens.worldGradients[i],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final points = [
                for (var j = 0; j < levels.length; j++)
                  Offset(
                    _xs[j % 4] * w,
                    40.0 +
                        j * _rowHeight +
                        LevelNode.circleTop +
                        LevelNode.circle / 2,
                  ),
              ];
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      key: ValueKey('world-path-${world.numero}'),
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
                          style: TextStyle(fontSize: Tokens.fontTitle + (j % 3) * 8),
                        ),
                      ),
                    ),
                  if (currentIdx >= 0) _owl(points[currentIdx], w),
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
                          imagePath:
                              imagenes[levelIconWord(levels[j], imagenes)],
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
