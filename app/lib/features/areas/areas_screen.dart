import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/games/areas.dart';
import 'package:silabilandia/features/areas/area_card.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/parents/parents_providers.dart';

/// Un adulto elige hasta tres áreas para empezar. Sale al crear un perfil y
/// se puede cambiar desde "Para padres".
class AreasScreen extends ConsumerStatefulWidget {
  const AreasScreen({required this.playerId, super.key});

  final int playerId;

  @override
  ConsumerState<AreasScreen> createState() => _AreasScreenState();
}

class _AreasScreenState extends ConsumerState<AreasScreen> {
  /// Null hasta que se toca algo: se ve lo guardado.
  List<Area>? _chosen;

  void _close() => context.canPop() ? context.pop() : context.go('/inicio');

  void _toggle(List<Area> now, Area a) => setState(
    () => _chosen = now.contains(a)
        ? [
            for (final x in now)
              if (x != a) x,
          ]
        : [...now, a],
  );

  Future<void> _save(List<Area> chosen) async {
    await ref
        .read(settingsRepositoryProvider)
        .saveAreas(widget.playerId, chosen);
    if (mounted) _close();
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(playerAreasProvider(widget.playerId)).value;
    final chosen = _chosen ?? saved ?? const <Area>[];
    final full = chosen.length == Area.maxChosen;
    return Scaffold(
      backgroundColor: Tokens.skyLight,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                Tokens.s16,
                Tokens.s16,
                Tokens.s16,
                Tokens.s4,
              ),
              child: Text(
                'Elige hasta 3 áreas para empezar',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: Tokens.fontTitle,
                  height: 1.15,
                  fontWeight: FontWeight.bold,
                  color: Tokens.ink,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: Tokens.s16),
              child: Text(
                'Para un adulto. Saldrán primero en el inicio; '
                'todo lo demás sigue abierto.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: Tokens.fontSmall, color: Tokens.ink),
              ),
            ),
            Expanded(
              child: GridView.extent(
                padding: const EdgeInsets.all(Tokens.s16),
                maxCrossAxisExtent: 240,
                childAspectRatio: 1.15,
                mainAxisSpacing: Tokens.s12,
                crossAxisSpacing: Tokens.s12,
                children: [
                  for (final a in Area.values)
                    AreaChoice(
                      key: ValueKey('area-${a.name}'),
                      area: a,
                      order: chosen.contains(a) ? chosen.indexOf(a) + 1 : null,
                      onTap: full && !chosen.contains(a)
                          ? null
                          : () => _toggle(chosen, a),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Tokens.s12),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: Tokens.s16,
                runSpacing: Tokens.s8,
                children: [
                  OptionButton(
                    label: 'Ahora no',
                    fontSize: Tokens.fontBody,
                    onTap: _close,
                  ),
                  OptionButton(
                    label: '¡Listo!',
                    fontSize: Tokens.fontBody,
                    color: Tokens.optionColors[3],
                    onTap: () => unawaited(_save(chosen)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
