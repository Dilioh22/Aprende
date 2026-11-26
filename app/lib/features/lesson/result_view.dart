import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:silabilandia/core/plural.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_icon.dart';
import 'package:silabilandia/domain/scoring.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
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
    super.key,
  });

  final Book book;
  final Level level;
  final LevelResult result;
  final bool hasNext;
  final VoidCallback onMap;
  final VoidCallback onRepeat;
  final VoidCallback onNext;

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
            if (word != null) ...[
              WordImage(
                book: widget.book,
                word: word,
                size: 130,
                borderColor: const Color(0xFFFFE08A),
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
              '${result.points} puntos',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Tokens.ink,
              ),
            ),
            const SizedBox(height: Tokens.s8),
            const Text(
              '¡Ganaste un sticker!',
              style: TextStyle(fontSize: 20, color: Tokens.ink),
            ),
            const SizedBox(height: Tokens.s24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Tokens.s16,
              runSpacing: Tokens.s16,
              children: [
                _ResultButton(
                  icon: Icons.replay_rounded,
                  label: 'Repetir',
                  color: const Color(0xFF3A86FF),
                  onTap: widget.onRepeat,
                ),
                _ResultButton(
                  icon: Icons.map_rounded,
                  label: 'Mapa',
                  color: Tokens.success,
                  onTap: widget.onMap,
                ),
                if (widget.hasNext)
                  _ResultButton(
                    icon: Icons.arrow_forward_rounded,
                    label: 'Siguiente',
                    color: Tokens.danger,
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
      color: earned ? Tokens.accent : const Color(0x66FFFFFF),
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

class _ResultButton extends StatelessWidget {
  const _ResultButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Tokens.white, width: 5),
          boxShadow: const [
            BoxShadow(color: Colors.black26, offset: Offset(0, 5)),
          ],
        ),
        child: Icon(icon, size: 44, color: Tokens.white),
      ),
    ),
  );
}
