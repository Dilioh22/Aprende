import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';
import 'package:silabilandia/core/plural.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_icon.dart';
import 'package:silabilandia/domain/scoring.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

/// Pantalla de fin de nivel: sticker con el dibujo, estrellas, puntos y botones.
class ResultView extends StatefulWidget {
  const ResultView({
    required this.level,
    required this.book,
    required this.result,
    required this.hasNext,
    required this.onMap,
    required this.onRepeat,
    required this.onNext,
    this.closing = LevelClosing.none,
    super.key,
  });

  final Book book;
  final Level level;
  final LevelResult result;
  final bool hasNext;
  final VoidCallback onMap;
  final VoidCallback onRepeat;
  final VoidCallback onNext;

  /// Si este nivel cierra un mundo o el libro.
  final LevelClosing closing;

  @override
  State<ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends State<ResultView> {
  final _starsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Una sola vez por pantalla final; los rebuilds no lo repiten.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final origin = _starsKey.currentContext;
      if (mounted && origin != null) burstConfetti(origin);
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final reduce = MediaQuery.of(context).disableAnimations;
    final word = levelIconWord(widget.level, widget.book.imagenes);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Tokens.s24),
        child: Column(
          children: [
            if (widget.level.figura != null) ...[
              LevelFigure(
                key: const Key('result-figura'),
                levelId: widget.level.id,
                estado: FiguraEstado.fiesta,
                etiqueta: widget.level.figura!.nombre,
                size: 96,
              ),
              const SizedBox(height: Tokens.s8),
            ],
            if (word != null) ...[
              WordImage(
                book: widget.book,
                word: word,
                size: 130,
                borderColor: Tokens.rimAmber,
                borderWidth: 4,
              ),
              const SizedBox(height: Tokens.s16),
            ],
            Semantics(
              key: _starsKey,
              label: estrellasTexto(result.stars),
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    _AnimatedStar(
                      earned: i < result.stars,
                      delay: Duration(milliseconds: 300 * i),
                      animate: !reduce,
                    ),
                ],
              ),
            ),
            const SizedBox(height: Tokens.s16),
            Text(
              resultMessage(result.stars),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: Tokens.fontHeading,
                fontWeight: FontWeight.bold,
                color: Tokens.ink,
              ),
            ),
            if (closingMessage(widget.closing) case final closing?) ...[
              const SizedBox(height: Tokens.s8),
              Text(
                '🎉 $closing 🎉',
                key: const Key('cierre'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: Tokens.fontTitle,
                  fontWeight: FontWeight.bold,
                  color: Tokens.ink,
                ),
              ),
            ],
            const SizedBox(height: Tokens.s8),
            Text(
              '${result.points} puntos',
              style: const TextStyle(
                fontSize: Tokens.fontTitle,
                fontWeight: FontWeight.bold,
                color: Tokens.ink,
              ),
            ),
            const SizedBox(height: Tokens.s8),
            const Text(
              '¡Ganaste un sticker!',
              style: TextStyle(fontSize: Tokens.fontBody, color: Tokens.ink),
            ),
            const SizedBox(height: Tokens.s24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Tokens.s16,
              runSpacing: Tokens.s16,
              children: [
                AppCircleButton(
                  icon: Icons.replay_rounded,
                  label: 'Repetir',
                  color: Tokens.blueAction,
                  size: 96,
                  iconSize: 44,
                  borderWidth: 5,
                  shadow: Tokens.shadowL,
                  onTap: widget.onRepeat,
                ),
                AppCircleButton(
                  icon: Icons.map_rounded,
                  label: 'Mapa',
                  color: Tokens.success,
                  size: 96,
                  iconSize: 44,
                  borderWidth: 5,
                  shadow: Tokens.shadowL,
                  onTap: widget.onMap,
                ),
                if (widget.hasNext)
                  OptionButton(
                    label: 'Siguiente ▶',
                    semanticLabel: 'Siguiente',
                    fontSize: Tokens.fontHeading,
                    color: Tokens.optionColors[3],
                    onTap: widget.onNext,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedStar extends StatelessWidget {
  const _AnimatedStar({
    required this.earned,
    required this.delay,
    required this.animate,
  });

  final bool earned;
  final Duration delay;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final star = Icon(
      Icons.star_rounded,
      size: 80,
      color: earned ? Tokens.accent : Tokens.whiteVeil,
    );
    if (!earned || !animate) return star;
    return star
        .animate(delay: delay)
        .scale(
          begin: Offset.zero,
          end: const Offset(1, 1),
          duration: 500.ms,
          curve: Curves.elasticOut,
        );
  }
}
