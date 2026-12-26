import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/features/create/work_view.dart';
import 'package:silabilandia/features/games/cover_card.dart';
import 'package:silabilandia/features/games/game_covers.dart';
import 'package:silabilandia/features/map/map_providers.dart';

/// Obras de muestra de las portadas.
const _drawingSample = DrawingWork(
  id: 0,
  lines: [
    DrawnLine(DrawnLine.rainbow, 70, [
      120, 480, 170, 300, 300, 160, 480, 110, 660, 160, 800, 300, 860, 480, //
    ]),
    DrawnLine(3, 60, [60, 520, 940, 520]),
  ],
);
const _paintSample = PaintWork(
  id: 0,
  picture: 4,
  colors: [6, 6, 1, 1, 2, 2, 5, 5],
);

/// Entrada de Crear: escena, dibujo, colorear y lo guardado.
class CreateScreen extends ConsumerStatefulWidget {
  const CreateScreen({super.key});

  @override
  ConsumerState<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends ConsumerState<CreateScreen> {
  void _say(String text) =>
      unawaited(ref.read(speechServiceProvider).speak(text));

  @override
  void initState() {
    super.initState();
    _say(kChooseCreate);
  }

  @override
  Widget build(BuildContext context) {
    final works = ref.watch(worksProvider).value ?? const [];
    Widget card(String title, Widget cover, int color, String route) =>
        CoverCard(
          title: title,
          cover: cover,
          color: Tokens.optionColors[color],
          onTap: () {
            _say(title);
            unawaited(context.push(route));
          },
        );
    return CoverGrid(
      title: kChooseCreate,
      onBack: () => context.go('/juegos'),
      children: [
        card(kScene, const CreateCover(), 3, '/crear/escena'),
        card(kDraw, const WorkView(_drawingSample), 0, '/crear/dibujo'),
        card(kPaint, const WorkView(_paintSample), 4, '/crear/colorear'),
        card(
          kWorks,
          works.isEmpty
              ? const ColoredBox(
                  color: Tokens.amberFill,
                  child: Icon(
                    Icons.photo_library_rounded,
                    size: 72,
                    color: Tokens.accent,
                  ),
                )
              : WorkView(works.first),
          1,
          '/crear/obras',
        ),
      ],
    );
  }
}

/// Mis obras: tocar una la abre para seguir; el bote la borra.
class WorksScreen extends ConsumerWidget {
  const WorksScreen({super.key});

  static String _route(Work w) => switch (w) {
    SceneWork() => '/crear/escena',
    DrawingWork() => '/crear/dibujo',
    PaintWork() => '/crear/colorear',
  };

  Future<void> _delete(BuildContext context, WidgetRef ref, Work w) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar esta obra?'),
        content: SizedBox(width: 200, height: 160, child: WorkView(w)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(
              'Cancelar',
              style: TextStyle(fontSize: Tokens.fontSmall, color: Tokens.ink),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Borrar',
              style: TextStyle(
                fontSize: Tokens.fontSmall,
                color: Tokens.danger,
              ),
            ),
          ),
        ],
      ),
    );
    if (sure != true) return;
    final player = await ref.read(currentPlayerProvider.future);
    if (player == null) return;
    await ref.read(worksRepositoryProvider).delete(player.id, w.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final works = ref.watch(worksProvider);
    final list = works.value ?? const <Work>[];
    return CoverGrid(
      title: kWorks,
      onBack: () => context.canPop() ? context.pop() : context.go('/crear'),
      header: works.hasValue && list.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(Tokens.s24),
              child: Text(
                'Aquí verás lo que guardes.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: Tokens.fontBody, color: Tokens.ink),
              ),
            )
          : null,
      children: [
        for (final w in list)
          Stack(
            key: ValueKey('obra-${w.id}'),
            children: [
              Positioned.fill(
                child: CoverCard(
                  title: WorkView.label(w).split(':').last.trim(),
                  cover: WorkView(w),
                  color: Tokens.white,
                  onTap: () => unawaited(context.push(_route(w), extra: w)),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: IconButton(
                  tooltip: 'Borrar ${WorkView.label(w)}',
                  iconSize: 32,
                  style: IconButton.styleFrom(
                    backgroundColor: Tokens.white,
                    foregroundColor: Tokens.danger,
                    minimumSize: const Size.square(52),
                  ),
                  onPressed: () => unawaited(_delete(context, ref, w)),
                  icon: const Icon(Icons.delete_rounded),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
