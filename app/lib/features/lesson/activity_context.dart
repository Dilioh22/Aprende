import 'dart:async';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';

/// Lo que cada vista necesita del exterior.
class ActivityContext {
  const ActivityContext({
    required this.book,
    required this.level,
    required this.speech,
    required this.hud,
    required this.onMistake,
    required this.onDone,
  });

  final Book book;
  final Level level;
  final SpeechService speech;

  /// Mensaje del globo y altavoz del escenario de la lección.
  final LessonHud hud;

  /// Se llama en cada fallo.
  final VoidCallback onMistake;

  /// Se llama cuando la actividad quedó resuelta (tras una breve pausa).
  final VoidCallback onDone;

  void say(String text) => unawaited(speech.speak(text));

  /// Fija el mensaje del globo y el altavoz (llamar tras el primer frame).
  void announce(String message, VoidCallback? speaker) {
    hud
      ..setMessage(message)
      ..setSpeaker(speaker);
  }
}
