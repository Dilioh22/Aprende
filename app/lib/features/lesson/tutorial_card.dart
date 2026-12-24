import 'dart:async';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';
import 'package:silabilandia/core/mascot/player_mascot.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/features/lesson/option_button.dart';

/// Texto y demostración de una actividad.
class TutorialSpec {
  const TutorialSpec({
    required this.title,
    required this.text,
    required this.chips,
    this.sequential = false,
  });

  final String title;
  final String text;

  /// Botones de ejemplo que se muestran en la demostración.
  final List<String> chips;

  /// Si es true la mano toca los botones uno tras otro, en orden.
  final bool sequential;
}

/// Tutorial por tipo de actividad (claves de `activityTypeKey`).
const tutorialSpecs = <String, TutorialSpec>{
  'look': TutorialSpec(
    title: 'Mira y escucha',
    text: 'Mira el dibujo. Toca el altavoz para escuchar la palabra.',
    chips: ['🔊'],
  ),
  'learn': TutorialSpec(
    title: 'Aprende',
    text: 'Escucha lo que te pido y toca la sílaba o la palabra correcta.',
    chips: ['ma', 'pe', 'lo'],
  ),
  'syllable': TutorialSpec(
    title: 'Escucha y toca',
    text: 'Escucha el sonido y toca la sílaba que oíste.',
    chips: ['ma', 'pe', 'lo'],
  ),
  'repeat': TutorialSpec(
    title: 'Repite y escúchate',
    text: 'Escucha la sílaba, toca el micrófono y dila tú.',
    chips: ['🔊', '🎤', '👂'],
    sequential: true,
  ),
  'image': TutorialSpec(
    title: '¿Cómo se llama?',
    text: 'Mira el dibujo y toca el nombre correcto.',
    chips: ['gato', 'sapo', 'casa'],
  ),
  'memory': TutorialSpec(
    title: 'Busca las parejas',
    text: 'Toca dos cartas: una sílaba y el dibujo que la lleva.',
    chips: ['ma', '👩'],
    sequential: true,
  ),
  'build': TutorialSpec(
    title: 'Arma la palabra',
    text: 'Toca las sílabas en orden para armar la palabra.',
    chips: ['ma', 'ri', 'po'],
    sequential: true,
  ),
  'sentence': TutorialSpec(
    title: 'Ordena la frase',
    text: 'Toca las palabras en orden para armar la frase.',
    chips: ['mi', 'mamá', 'me', 'ama'],
    sequential: true,
  ),
  'trace': TutorialSpec(
    title: 'Traza con el dedo',
    text: 'Empieza en el punto verde y sigue la flecha.',
    chips: ['🟢', '➡️'],
    sequential: true,
  ),
};

/// Tarjeta de bienvenida a una actividad: Lalo explica en voz alta y una
/// mano muestra cómo se juega. Después viene una práctica sin puntos.
class TutorialCard extends StatefulWidget {
  const TutorialCard({
    required this.typeKey,
    required this.speech,
    required this.onStart,
    this.showMascot = true,
    super.key,
  });

  final String typeKey;
  final SpeechService speech;
  final VoidCallback onStart;

  /// Falso si la figura del nivel ya acompaña desde el globo.
  final bool showMascot;

  @override
  State<TutorialCard> createState() => _TutorialCardState();
}

class _TutorialCardState extends State<TutorialCard> {
  Timer? _timer;
  int _step = 0;

  TutorialSpec get _spec => tutorialSpecs[widget.typeKey]!;

  void _say() =>
      unawaited(widget.speech.speak('${_spec.title}. ${_spec.text}'));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _say();
      if (!MediaQuery.of(context).disableAnimations) {
        _timer = Timer.periodic(const Duration(milliseconds: 900), (_) {
          if (mounted) setState(() => _step++);
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spec = _spec;
    final n = spec.chips.length;
    final active = spec.sequential ? _step % n : 0;
    final pressed = spec.sequential || _step.isOdd;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.showMascot) ...[
          const PlayerMascot(mood: LaloMood.happy, size: 110),
          const SizedBox(height: Tokens.s8),
        ],
        AppCard(
 width: double.infinity,
 padding: const EdgeInsets.all(Tokens.s16),
 child: Column(
            children: [
              Text(
                spec.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: Tokens.fontTitle,
                  fontWeight: FontWeight.bold,
                  color: Tokens.ink,
                ),
              ),
              const SizedBox(height: Tokens.s8),
              Text(
                spec.text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: Tokens.fontBody, color: Tokens.ink),
              ),
              const SizedBox(height: Tokens.s16),
              ExcludeSemantics(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: Tokens.s16,
                  children: [
                    for (var i = 0; i < n; i++)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OptionButton(
                            label: spec.chips[i],
                            fontSize: Tokens.fontTitle,
                            onTap: null,
                            state: i == active && pressed
                                ? OptionState.right
                                : OptionState.idle,
                          ),
                          SizedBox(
                            height: 40,
                            child: i == active
                                ? const Text(
                                    '👆',
                                    style: TextStyle(fontSize: Tokens.fontDisplay),
                                  )
                                : null,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Tokens.s16),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Tokens.s16,
          runSpacing: Tokens.s8,
          children: [
            AppCircleButton(
              icon: Icons.volume_up_rounded,
              label: 'Escuchar otra vez',
              onTap: _say,
            ),
            OptionButton(
              label: '¡Vamos!',
              fontSize: Tokens.fontTitle,
              state: OptionState.right,
              onTap: widget.onStart,
            ),
          ],
        ),
      ],
    );
  }
}
