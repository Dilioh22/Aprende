import 'dart:async';

import 'package:flutter/foundation.dart' show clampDouble;
import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

/// Mira y escucha el dibujo del nivel.
class LookView extends StatefulWidget {
  const LookView({required this.ctx, super.key});

  final ActivityContext ctx;

  @override
  State<LookView> createState() => _LookViewState();
}

class _LookViewState extends State<LookView>
    with SingleTickerProviderStateMixin {
  late final String _word = widget.ctx.level.palabrasConImagen.isNotEmpty
      ? widget.ctx.level.palabrasConImagen.first
      : widget.ctx.level.etiqueta;

  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  bool _bobStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _bob
        ..stop()
        ..value = 0.5;
      _bobStarted = false;
    } else if (!_bobStarted) {
      _bobStarted = true;
      unawaited(_bob.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.ctx
        ..announce('Mira y escucha', () => widget.ctx.say(_word))
        ..say(_word);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctx;
    // El dibujo se achica en pantallas bajas para que "Seguir ▶" quepa sin
    // desplazar: la lección ocupa ~460 dp en barra, búho, tarjeta, palabra y
    // botón; en pantallas altas sigue midiendo 230.
    // SafeArea no cambia `size`: se restan a mano las barras del sistema.
    final bars = MediaQueryData.fromView(View.of(context)).padding;
    final picture = clampDouble(
      MediaQuery.sizeOf(context).height - bars.top - bars.bottom - 460,
      110,
      230,
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Tokens.s16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Tokens.white, width: 5),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFBFE9FF),
            Color(0xFFE8F8FF),
            Color(0xFF8FDC6A),
            Color(0xFF6CC24A),
          ],
          stops: [0, 0.55, 0.55, 1],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _bob,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, 8 * (2 * _bob.value - 1)),
              child: child,
            ),
            child: GestureDetector(
              onTap: () => c.say(_word),
              child: WordImage(book: c.book, word: _word, size: picture),
            ),
          ),
          const SizedBox(height: Tokens.s16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
            decoration: BoxDecoration(
              color: Tokens.white,
              borderRadius: BorderRadius.circular(Tokens.radiusL),
              border: Border.all(color: const Color(0xFFFFE08A), width: 4),
            ),
            // Una sola línea aunque el texto del sistema sea grande.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _word,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Tokens.pink,
                ),
              ),
            ),
          ),
          const SizedBox(height: Tokens.s16),
          OptionButton(
            label: 'Seguir ▶',
            fontSize: 24,
            color: Tokens.optionColors[3],
            onTap: c.onDone,
          ),
        ],
      ),
    );
  }
}
