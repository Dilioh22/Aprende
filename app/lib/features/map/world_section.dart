import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/mascot/player_mascot.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_icon.dart';
import 'package:silabilandia/domain/level_status.dart';
import 'package:silabilandia/features/map/level_node.dart';
import 'package:silabilandia/features/map/path_painter.dart';

const _rowHeight = 150.0;
const _xs = [0.5, 0.24, 0.5, 0.76];

/// Un mundo del mapa: portada, nombre con el avance y camino de niveles.
class WorldSection extends StatelessWidget {
  const WorldSection({
    required this.world,
    required this.index,
    required this.levels,
    required this.statusById,
    required this.stars,
    required this.imagenes,
    required this.currentKey,
    required this.onLockedTap,
    required this.onOpen,
    required this.cover,
    required this.decor,
    this.art,
    super.key,
  });

  final Map<String, String> imagenes;

  /// Portada del mundo.
  final Widget cover;

  /// Cinco emojis para adornar el camino.
  final List<String> decor;

  /// Lo que va en el círculo de un nivel sin dibujo (null = su etiqueta).
  final Widget? Function(Level)? art;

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
                child: cover,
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
                          decor[j % decor.length],
                          style: TextStyle(
                            fontSize: Tokens.fontTitle + (j % 3) * 8,
                          ),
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
                          art: art?.call(levels[j]),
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
