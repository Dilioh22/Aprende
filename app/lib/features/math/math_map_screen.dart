import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_status.dart';
import 'package:silabilandia/domain/math/math_levels.dart';
import 'package:silabilandia/features/extras/extras_bar.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/map/map_header.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/map/world_section.dart';
import 'package:silabilandia/features/math/math_cover.dart';
import 'package:silabilandia/features/math/number_3d.dart';

const _decor = ['🌳', '⭐', '🎈', '☁️', '🌷'];

/// Los niveles con la forma que usa el mapa.
final List<Level> _mapLevels = [
  for (final (i, l) in mathLevels.indexed)
    Level(
      orden: i,
      id: l.id,
      mundo: l.world,
      etiqueta: l.label,
      silabas: const [],
      palabras: const [],
      palabrasConImagen: const [],
      frases: const [],
      color: Tokens.optionColors[i % Tokens.optionColors.length].toARGB32(),
    ),
];

/// Mapa de Matemáticas. El primer nivel de cada mundo está siempre abierto,
/// para que cada niño empiece por lo que le toca; los demás se abren en orden.
class MathMapScreen extends ConsumerStatefulWidget {
  const MathMapScreen({this.world, super.key});

  /// Mundo (1 a 8) al que baja al abrir; null para seguir donde iba.
  final int? world;

  @override
  ConsumerState<MathMapScreen> createState() => _MathMapScreenState();
}

class _MathMapScreenState extends ConsumerState<MathMapScreen> {
  /// Una por mundo: cada uno tiene su nivel actual.
  final _currentKeys = [for (final _ in mathWorlds) GlobalKey()];
  bool _scrolled = false;

  /// Baja al mundo donde el niño iba: el último con algo ganado.
  void _scrollOnce(Map<String, int> stars) {
    if (_scrolled) return;
    _scrolled = true;
    final asked = widget.world?.clamp(1, mathWorlds.length);
    var world = 0;
    for (final l in mathLevels) {
      if (stars.containsKey(l.id)) world = l.world - 1;
    }
    if (asked != null) world = asked - 1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _currentKeys[world].currentContext;
      if (target == null || !target.mounted) return;
      if (stars.isEmpty && (asked ?? 1) == 1) return;
      final reduce = MediaQuery.disableAnimationsOf(target);
      unawaited(
        Scrollable.ensureVisible(
          target,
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

  /// En el círculo va el número o la cuenta en 3D, o las figuras del nivel.
  static Widget _art(Level level) {
    final topic = mathLevelById(level.id)!.topic;
    if (topic is MixedTopic) {
      return Row(
        children: [
          for (final item in topic.items.take(2))
            Objeto3d(item: item, size: 40),
        ],
      );
    }
    final color = Tokens.onColor(Tokens.accessibleFill(Color(level.color)));
    Widget number(String text) =>
        Number3d(text, size: Tokens.fontDisplay, color: color);
    // "hasta 10" y "todas" no se leen en el círculo: va el signo grande y, si
    // hay, el número debajo.
    if (topic is OperationTopic && level.etiqueta.contains(RegExp('[a-z]'))) {
      final upTo = RegExp(r'\d+').stringMatch(level.etiqueta);
      return Column(
        children: [
          number(topic.op.sign),
          if (upTo != null) number(upTo),
        ],
      );
    }
    return number(level.etiqueta);
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(currentPlayerProvider);
    final progress = ref.watch(mathProgressProvider);
    if (player.hasError || progress.hasError) {
      return Scaffold(
        body: FriendlyError(
          onRetry: () => ref
            ..invalidate(currentPlayerProvider)
            ..invalidate(mathProgressProvider),
        ),
      );
    }
    if (player.hasValue && player.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/players');
      });
    }
    final p = player.value;
    final rows = progress.value;
    if (p == null || rows == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final stars = {for (final e in rows.entries) e.key: e.value.stars};
    _scrollOnce(stars);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/inicio');
      },
      child: Scaffold(
        bottomNavigationBar: const _TablesBar(),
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
                    title: 'Matemáticas',
                    player: p,
                    levelsDone: mathLevels
                        .where((l) => stars.containsKey(l.id))
                        .length,
                    levelsTotal: mathLevels.length,
                    stars: rows.values.fold(0, (s, r) => s + r.stars),
                    points: rows.values.fold(0, (s, r) => s + r.bestPoints),
                  ),
                  for (final w in mathWorlds) _world(w, stars),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _world(World w, Map<String, int> stars) {
    final levels = [
      for (final l in _mapLevels)
        if (l.mundo == w.numero) l,
    ];
    final statuses = computeStatuses(levels, stars);
    return WorldSection(
      world: w,
      index: w.numero - 1,
      levels: levels,
      statusById: {
        for (final (i, l) in levels.indexed) l.id: statuses[i],
      },
      stars: stars,
      imagenes: const {},
      cover: MathCover.world(w.numero),
      decor: _decor,
      art: _art,
      currentKey: _currentKeys[w.numero - 1],
      onLockedTap: _lockedMessage,
      onOpen: (l) => unawaited(context.push('/mate/${l.id}')),
    );
  }
}

/// Entrada a las tablas y a trazar números, siempre a la vista.
class _TablesBar extends StatelessWidget {
  const _TablesBar();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Tokens.skyLight,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Tokens.s16,
          Tokens.s8,
          Tokens.s16,
          Tokens.s12,
        ),
        child: Row(
          children: [
            Expanded(
              child: ExtrasEntry(
                emoji: '🧮',
                label: 'Las tablas',
                color: Tokens.optionColors[4],
                onTap: () => unawaited(context.push('/tablas')),
              ),
            ),
            const SizedBox(width: Tokens.s8),
            Expanded(
              child: ExtrasEntry(
                emoji: '✏️',
                label: 'Trazar',
                color: Tokens.optionColors[3],
                onTap: () => unawaited(context.push('/trazar?numeros=1')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
