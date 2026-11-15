import 'package:flutter/foundation.dart';

/// Una actividad dentro de un nivel. Cada tipo corresponde a un widget.
@immutable
sealed class Activity {
  const Activity();
}

/// Mira y escucha la imagen del nivel (introducción).
class LookActivity extends Activity {
  const LookActivity();

  @override
  String toString() => 'Look';
}

/// Aprende: toca cada sílaba y palabra cuando se pide.
class LearnActivity extends Activity {
  const LearnActivity();

  @override
  String toString() => 'Learn';
}

/// Escucha una sílaba y tócala entre las opciones.
class SyllableListenActivity extends Activity {
  const SyllableListenActivity({required this.syllable, required this.options});

  final String syllable;
  final List<String> options;

  @override
  String toString() => 'SyllableListen($syllable,$options)';
}

/// Ve la imagen y elige cómo se llama.
class ImageToWordActivity extends Activity {
  const ImageToWordActivity({required this.word, required this.options});

  final String word;
  final List<String> options;

  @override
  String toString() => 'ImageToWord($word,$options)';
}

/// Arma la palabra ordenando sus sílabas.
class BuildWordActivity extends Activity {
  const BuildWordActivity({required this.word, required this.syllables});

  final String word;
  final List<String> syllables;

  @override
  String toString() => 'BuildWord($word,$syllables)';
}

/// Ordena las palabras de la frase; si [trace] es true, además se traza.
class OrderSentenceActivity extends Activity {
  const OrderSentenceActivity({required this.sentence, required this.trace});

  final String sentence;
  final bool trace;

  List<String> get words => sentence.split(' ');

  @override
  String toString() => 'OrderSentence($sentence,trace=$trace)';
}

/// Clave estable por tipo de actividad (para tutoriales vistos, historial).
String activityTypeKey(Activity a) => switch (a) {
      LookActivity() => 'look',
      LearnActivity() => 'learn',
      SyllableListenActivity() => 'syllable',
      ImageToWordActivity() => 'image',
      BuildWordActivity() => 'build',
      OrderSentenceActivity() => 'sentence',
    };
