import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/domain/games/emotion.dart';
import 'package:silabilandia/domain/games/game_activity.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/features/games/game_widgets.dart';
import 'package:silabilandia/features/games/logic_views.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/math/math_views.dart';

/// Personaje 3D con la cara de una emoción, en movimiento.
class EmotionFace extends StatelessWidget {
  const EmotionFace(this.emotion, this.actor, {required this.size, super.key});

  final Emotion emotion;
  final EmotionActor actor;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    actor.asset(emotion),
    width: size,
    height: size,
    gaplessPlayback: true,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => SizedBox.square(
      dimension: size,
      child: Center(
        child: Text(
          emotion.face,
          style: const TextStyle(
            fontSize: Tokens.fontSmall,
            color: Tokens.ink,
          ),
        ),
      ),
    ),
  );
}

/// Color de fondo de cada emoción.
Color emotionColor(Emotion e) => switch (e) {
  Emotion.alegre => Tokens.rimAmber,
  Emotion.triste => Tokens.sky,
  Emotion.enojado => Tokens.learnWrongBg,
  Emotion.asustado => Tokens.worldGradients[2][0],
  Emotion.sorprendido => Tokens.sand,
  Emotion.tranquilo => Tokens.learnDoneBg,
};

/// Presenta una emoción: qué cara tiene y qué se puede hacer con ella.
class MeetEmotionView extends StatefulWidget {
  const MeetEmotionView({required this.activity, required this.ctx, super.key});

  final MeetEmotionGame activity;
  final LessonContext ctx;

  @override
  State<MeetEmotionView> createState() => _MeetEmotionViewState();
}

class _MeetEmotionViewState extends State<MeetEmotionView>
    with SolvableMixin<MeetEmotionView>, AskOnStart<MeetEmotionView> {
  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => widget.activity.emotion.meet;

  void _next() {
    if (solved) return;
    ctx.say(widget.activity.emotion.face);
    burstConfetti(context);
    solve(ctx.onDone, delay: const Duration(milliseconds: 1200));
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SlabButton(
          key: const ValueKey('meet'),
          label: 'Cara ${a.emotion.face}. Toca para seguir',
          color: emotionColor(a.emotion),
          width: 220,
          height: 228,
          radius: Tokens.radiusXL,
          onTap: _next,
          child: EmotionFace(a.emotion, a.actor, size: 200),
        ),
        const SizedBox(height: Tokens.s16),
        OptionButton(
          label: 'Siguiente ▶',
          semanticLabel: 'Siguiente',
          fontSize: Tokens.fontTitle,
          color: Tokens.optionColors[3],
          onTap: _next,
        ),
      ],
    );
  }
}

/// "Toca la cara enojada".
class PickEmotionView extends StatefulWidget {
  const PickEmotionView({required this.activity, required this.ctx, super.key});

  final PickEmotionGame activity;
  final LessonContext ctx;

  @override
  State<PickEmotionView> createState() => _PickEmotionViewState();
}

class _PickEmotionViewState extends State<PickEmotionView>
    with
        SolvableMixin<PickEmotionView>,
        PickMixin<PickEmotionView>,
        AskOnStart<PickEmotionView> {
  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => sayPickFace(widget.activity.target);

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return EmotionOptions(
      options: a.options,
      actor: a.actor,
      stateOf: stateOf,
      onTap: (i) => pick(
        i,
        ok: a.options[i] == a.target,
        say: a.target.face,
      ),
    );
  }
}

/// Caras para elegir, de dos en dos o tres en fila.
class EmotionOptions extends StatelessWidget {
  const EmotionOptions({
    required this.options,
    required this.actor,
    required this.stateOf,
    required this.onTap,
    this.size = 132,
    super.key,
  });

  final List<Emotion> options;
  final EmotionActor actor;
  final OptionState Function(int) stateOf;
  final void Function(int) onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: Tokens.s12,
    runSpacing: Tokens.s12,
    children: [
      for (final (i, e) in options.indexed)
        SlabButton(
          key: ValueKey('pick-$i'),
          label: 'cara ${e.face}',
          // Un solo color: el fondo no debe dar la respuesta.
          color: Tokens.skyLight,
          width: size,
          height: size + 8,
          state: stateOf(i),
          onTap: () => onTap(i),
          child: EmotionFace(e, actor, size: size - 14),
        ),
    ],
  );
}

/// "Se le cayó el helado. ¿Cómo se siente?": valen todas las caras que
/// tengan sentido.
class SituationView extends StatefulWidget {
  const SituationView({required this.activity, required this.ctx, super.key});

  final SituationGame activity;
  final LessonContext ctx;

  @override
  State<SituationView> createState() => _SituationViewState();
}

class _SituationViewState extends State<SituationView>
    with
        SolvableMixin<SituationView>,
        PickMixin<SituationView>,
        AskOnStart<SituationView> {
  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => saySituation(widget.activity.situation);

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppCard(
          width: 150,
          height: 150,
          borderColor: Tokens.rimAmber,
          clipBehavior: Clip.antiAlias,
          color: Tokens.fondoDibujo,
          child: Semantics(
            label: a.situation.text,
            child: Image.asset(
              a.situation.asset,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
        const SizedBox(height: Tokens.s16),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              for (final (i, e) in a.options.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Tokens.s4),
                  child: SlabButton(
                    key: ValueKey('pick-$i'),
                    label: 'cara ${e.face}',
                    color: Tokens.skyLight,
                    width: 100,
                    height: 108,
                    state: stateOf(i),
                    onTap: () => pick(
                      i,
                      ok: a.situation.feels.contains(e),
                      say: kFeelsLikeThat,
                      delay: const Duration(milliseconds: 2200),
                    ),
                    child: EmotionFace(e, a.actor, size: 90),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
