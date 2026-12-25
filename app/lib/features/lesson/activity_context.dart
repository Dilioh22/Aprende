import 'dart:async';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/phrases.dart';

/// Lo que cada vista necesita del exterior.
class ActivityContext extends LessonContext {
  const ActivityContext({
    required this.book,
    required this.level,
    required super.speech,
    required super.hud,
    required super.onMistake,
    required super.onDone,
    super.onCheer,
    this.onSyllable,
  });

  final Book book;
  final Level level;

  /// Se llama una vez por cada sílaba que el niño tuvo que reconocer, con si
  /// acertó a la primera (alimenta el resumen para padres y el repaso).
  final void Function(String syllable, {required bool correct})? onSyllable;
}

/// Voz, globo y avisos de una lección, sea de Español o de Matemáticas.
class LessonContext {
  const LessonContext({
    required this.speech,
    required this.hud,
    required this.onMistake,
    required this.onDone,
    this.onCheer,
  });

  final SpeechService speech;

  /// Mensaje del globo y altavoz del escenario de la lección.
  final LessonHud hud;

  /// Se llama en cada fallo.
  final VoidCallback onMistake;

  /// Se llama cuando la actividad quedó resuelta (tras una breve pausa).
  final VoidCallback onDone;

  /// Se llama en los aciertos parciales (p. ej. cada letra trazada), para que
  /// la figura del nivel los celebre.
  final VoidCallback? onCheer;

  void say(String text) => unawaited(speech.speak(text));

  /// Dice la [instruction] y, pasado [wait] (lo que dura su clip: speak corta
  /// el audio anterior), dice el [target]. Quien llama guarda el Timer y lo
  /// cancela en dispose; [isActive] (p. ej. `() => mounted`) evita hablar si la
  /// vista ya se cerró.
  Timer sayInstruction(
    String instruction,
    Duration wait,
    String target, {
    required bool Function() isActive,
  }) {
    say(instruction);
    return Timer(wait, () {
      if (isActive()) say(target);
    });
  }

  /// Fallo: cuenta el error y avisa con la misma frase amable, en el globo y en
  /// voz alta, en todas las actividades.
  void miss() {
    onMistake();
    hud.setMessage(kTryAgain);
    say(kTryAgain);
  }

  /// Acierto: mensaje amable en el globo (la voz dice la sílaba o la palabra).
  void hit() => hud.setMessage(kWellDone);

  /// Fija el mensaje del globo y el altavoz (llamar tras el primer frame).
  ///
  /// [letters] es la parte final de [message] que el niño lee (la sílaba o
  /// palabra pedida): se muestra con su tipo de letra.
  void announce(String message, VoidCallback? speaker, {String? letters}) {
    hud
      ..setMessage(message, letters: letters)
      ..setSpeaker(speaker);
  }
}
