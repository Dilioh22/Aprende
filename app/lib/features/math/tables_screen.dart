import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/plural.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/core/widgets/app_tile.dart';
import 'package:silabilandia/domain/math/math_levels.dart';
import 'package:silabilandia/domain/math/math_speech.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/math/number_3d.dart';

/// Las diez tablas, con las estrellas ganadas al practicar cada una.
class TablesScreen extends ConsumerStatefulWidget {
  const TablesScreen({super.key});

  @override
  ConsumerState<TablesScreen> createState() => _TablesScreenState();
}

class _TablesScreenState extends ConsumerState<TablesScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(ref.read(speechServiceProvider).speak(kChooseTable));
  }

  @override
  Widget build(BuildContext context) {
    final rows = ref.watch(mathProgressProvider).value ?? const {};
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/matematicas');
      },
      child: Scaffold(
        backgroundColor: Tokens.sky,
        body: SafeArea(
          child: Column(
            children: [
              TablesBar(
                title: kChooseTable,
                onBack: () => context.go('/matematicas'),
              ),
              Expanded(
                child: GridView.count(
                  padding: const EdgeInsets.all(Tokens.s16),
                  crossAxisCount: 2,
                  mainAxisSpacing: Tokens.s16,
                  crossAxisSpacing: Tokens.s16,
                  childAspectRatio: 1.25,
                  children: [
                    for (final n in kTables)
                      _Card(
                        n: n,
                        stars: rows[tableLevelId(n)]?.stars ?? 0,
                        onTap: () => unawaited(context.push('/tabla/$n')),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barra con la flecha de volver y el título.
class TablesBar extends StatelessWidget {
  const TablesBar({required this.title, required this.onBack, super.key});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Tokens.s16,
      Tokens.s8,
      Tokens.s16,
      Tokens.s8,
    ),
    child: Row(
      children: [
        AppCircleButton(
          icon: Icons.arrow_back_rounded,
          label: 'Volver',
          onTap: onBack,
        ),
        const SizedBox(width: Tokens.s12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: Tokens.fontHeading,
              fontWeight: FontWeight.bold,
              color: Tokens.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.n, required this.stars, required this.onTap});

  final int n;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Tokens.optionColors[n % Tokens.optionColors.length];
    return Semantics(
      button: true,
      label: 'Tabla del $n, ${estrellasTexto(stars)}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: AppTile(
          color: color,
          padding: const EdgeInsets.all(Tokens.s8),
          child: Column(
            children: [
              Expanded(
                child: FittedBox(
                  child: Number3d(
                    '$n',
                    size: Tokens.fontNumberHero,
                    color: Tokens.white,
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    Icon(
                      Icons.star_rounded,
                      size: 26,
                      color: i < stars ? Tokens.gold : Tokens.whiteVeil,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
