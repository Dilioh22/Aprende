import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';
import 'package:silabilandia/core/mascot/player_mascot.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/domain/book.dart';

/// Marco de una lección: barra de avance, escenario y la tarjeta del
/// ejercicio (al terminar, [child] va suelto sobre el fondo).
class LessonFrame extends StatelessWidget {
  const LessonFrame({
    required this.progress,
    required this.finished,
    required this.onClose,
    required this.stage,
    required this.child,
    super.key,
  });

  final double progress;
  final bool finished;
  final VoidCallback onClose;
  final Widget stage;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Tokens.sky,
            Tokens.skyLight,
            Tokens.grassLight,
            Tokens.grass,
          ],
          stops: [0, 0.45, 0.45, 1],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _TopBar(progress: progress, onClose: onClose),
            stage,
            Expanded(
              child: finished
                  ? child
                  : Container(
                      margin: const EdgeInsets.fromLTRB(
                        Tokens.s16,
                        Tokens.s8,
                        Tokens.s16,
                        Tokens.s16,
                      ),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Tokens.cream,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Tokens.white, width: 5),
                        boxShadow: const [Tokens.shadowXL],
                      ),
                      child: child,
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Escenario: la figura del nivel (o el compañero del niño, si el nivel no
/// tiene) con su globo de diálogo y el altavoz.
class LessonStage extends StatelessWidget {
  const LessonStage({
    required this.mood,
    required this.message,
    required this.onSpeak,
    this.levelId = '',
    this.figura,
    this.figuraEstado = FiguraEstado.reposo,
    this.letters,
    super.key,
  });

  final LaloMood mood;
  final String levelId;
  final Figura? figura;
  final FiguraEstado figuraEstado;
  final String message;

  /// Final de [message] con el tipo de letra del niño (null si nada).
  final String? letters;
  final VoidCallback? onSpeak;

  Widget _message(BuildContext context) {
    const style = TextStyle(
      fontSize: Tokens.fontSmall,
      fontWeight: FontWeight.bold,
      color: Tokens.ink,
    );
    final read = letters;
    if (read == null || !message.endsWith(read)) {
      return Text(message, style: style);
    }
    final letterStyle = LetterStyleScope.of(context);
    final before = message.substring(0, message.length - read.length);
    final shown = letterStyle.show(read);
    // Solo la cursiva mezcla dos fuentes en el mismo mensaje.
    if (letterStyle != LetterStyle.cursive) {
      return Text('$before$shown', style: style);
    }
    return Text.rich(
      TextSpan(
        text: before,
        children: [TextSpan(text: shown, style: letterStyle.style(style))],
      ),
      style: style,
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Tokens.s16),
    child: Row(
      children: [
        if (figura != null)
          LevelFigure(
            key: const Key('lesson-figura'),
            levelId: levelId,
            estado: figuraEstado,
            etiqueta: figura!.nombre,
            size: 92,
          )
        else
          PlayerMascot(mood: mood, size: 92),
        const SizedBox(width: Tokens.s4),
        CustomPaint(
          size: const Size(12, 20),
          painter: _BubbleTail(),
        ),
        Expanded(
          child: Container(
            key: const Key('lesson-bubble'),
            constraints: const BoxConstraints(minHeight: Tokens.minTouch),
            padding: const EdgeInsets.all(Tokens.s8),
            decoration: BoxDecoration(
              color: Tokens.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                Tokens.shadowM,
              ],
            ),
            child: Row(
              children: [
                if (onSpeak != null) ...[
                  AppCircleButton(
                    icon: Icons.volume_up_rounded,
                    label: 'Escuchar otra vez',
                    color: Tokens.blueAction,
                    onTap: onSpeak!,
                  ),
                  const SizedBox(width: Tokens.s8),
                ],
                Expanded(
                  child: _message(context),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Flecha del globo, apuntando a quien habla (a la izquierda).
class _BubbleTail extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = Tokens.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.progress,
    required this.onClose,
  });

  final double progress;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Tokens.s16,
      vertical: Tokens.s8,
    ),
    child: Row(
      children: [
        AppCircleButton(
          icon: Icons.arrow_back_rounded,
          label: 'Salir al mapa',
          iconSize: 32,
          onTap: onClose,
        ),
        const SizedBox(width: Tokens.s16),
        Expanded(
          child: Semantics(
            label: 'Avance ${(progress * 100).round()} por ciento',
            excludeSemantics: true,
            child: Container(
              height: 22,
              decoration: BoxDecoration(
                color: Tokens.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Tokens.white, width: 3),
              ),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 500),
                builder: (_, v, _) => FractionallySizedBox(
                  widthFactor: v.clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        end: Alignment(-0.85, 0),
                        colors: [Tokens.success, Tokens.successLight],
                        stops: [0.5, 0.5],
                        tileMode: TileMode.repeated,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
