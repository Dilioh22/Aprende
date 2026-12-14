import 'dart:async';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';
import 'package:silabilandia/core/mascot/player_mascot.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';

/// Pregunta amable antes de salir de una lección sin terminar. Devuelve
/// `true` si el niño confirma que quiere salir.
Future<bool> confirmExitLesson(
  BuildContext context,
  SpeechService speech,
) async {
  unawaited(speech.speak(kExitQuestion));
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _ExitDialog(),
  );
  return result ?? false;
}

class _ExitDialog extends StatelessWidget {
  const _ExitDialog();

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Tokens.cream,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Tokens.radiusL),
    ),
    child: Padding(
      padding: const EdgeInsets.all(Tokens.s24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PlayerMascot(mood: LaloMood.thinking, size: 110),
            const SizedBox(height: Tokens.s8),
            const Text(
              kExitQuestion,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: Tokens.fontTitle,
                fontWeight: FontWeight.bold,
                color: Tokens.ink,
              ),
            ),
            const SizedBox(height: Tokens.s8),
            const Text(
              'Si sales ahora, empiezas el nivel de nuevo.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: Tokens.fontSmall, color: Tokens.ink),
            ),
            const SizedBox(height: Tokens.s24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Tokens.s16,
              runSpacing: Tokens.s16,
              children: [
                OptionButton(
                  label: 'Seguir jugando',
                  fontSize: Tokens.fontTitle,
                  color: Tokens.success,
                  onTap: () => Navigator.of(context).pop(false),
                ),
                OptionButton(
                  label: 'Salir',
                  fontSize: Tokens.fontTitle,
                  color: Tokens.optionColors[1],
                  onTap: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
