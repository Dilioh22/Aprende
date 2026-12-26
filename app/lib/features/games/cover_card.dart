import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';

/// Tarjeta con portada 3D y nombre; si se dan, muestra las estrellas ganadas.
class CoverCard extends StatelessWidget {
  const CoverCard({
    required this.title,
    required this.cover,
    required this.color,
    required this.onTap,
    this.stars,
    this.done = false,
    super.key,
  });

  final String title;
  final Widget cover;
  final Color color;
  final VoidCallback onTap;

  /// Null si no lleva estrellas.
  final int? stars;

  /// Marca de "ya lo hizo" para lo que no da estrellas.
  final bool done;

  @override
  Widget build(BuildContext context) {
    final fg = Tokens.onColor(color);
    return Semantics(
      button: true,
      label: [
        title,
        if (stars != null) '$stars de 3 estrellas',
        if (done) 'hecho',
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: AppCard(
          color: color,
          borderColor: Tokens.white,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cover),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Tokens.s8,
                  Tokens.s4,
                  Tokens.s8,
                  Tokens.s6,
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: 30,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: Tokens.fontBody,
                            fontWeight: FontWeight.bold,
                            color: fg,
                          ),
                        ),
                      ),
                    ),
                    if (stars case final stars?)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Icon(
                              i < stars
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 26,
                              color: i < stars ? Tokens.gold : fg,
                            ),
                        ],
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

/// Pantalla de portadas: cielo, flecha de volver, título y cuadrícula.
class CoverGrid extends StatelessWidget {
  const CoverGrid({
    required this.title,
    required this.onBack,
    required this.children,
    this.header,
    super.key,
  });

  final String title;
  final VoidCallback onBack;
  final Widget? header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) onBack();
    },
    child: Scaffold(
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
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Tokens.s16,
                  vertical: Tokens.s8,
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
                        maxLines: 2,
                        style: const TextStyle(
                          fontSize: Tokens.fontHeading,
                          height: 1.1,
                          fontWeight: FontWeight.bold,
                          color: Tokens.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ?header,
              Expanded(
                child: GridView.extent(
                  padding: const EdgeInsets.fromLTRB(
                    Tokens.s16,
                    Tokens.s8,
                    Tokens.s16,
                    Tokens.s24,
                  ),
                  maxCrossAxisExtent: 260,
                  mainAxisSpacing: Tokens.s16,
                  crossAxisSpacing: Tokens.s16,
                  childAspectRatio: .98,
                  children: children,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
