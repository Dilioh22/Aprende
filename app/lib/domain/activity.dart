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
  const SyllableListenActivity({
    required this.syllable,
    required this.options,
    this.review = false,
  });

  final String syllable;
  final List<String> options;

  /// Repaso de una sílaba de otro nivel que al niño le cuesta: ni suma puntos
  /// ni resta estrellas en este.
  final bool review;

  @override
  String toString() => 'SyllableListen($syllable,$options)';
}

/// Escucha la sílaba, grábala con tu voz y compara las dos.
class RepeatActivity extends Activity {
  const RepeatActivity({required this.syllable});

  final String syllable;

  @override
  String toString() => 'Repeat($syllable)';
}

/// Ve la imagen y elige cómo se llama.
class ImageToWordActivity extends Activity {
  const ImageToWordActivity({required this.word, required this.options});

  final String word;
  final List<String> options;

  @override
  String toString() => 'ImageToWord($word,$options)';
}

/// Una pareja del juego de memoria: la sílaba y el dibujo que la lleva.
@immutable
class MemoryPair {
  const MemoryPair({required this.syllable, required this.word});

  final String syllable;
  final String word;

  @override
  String toString() => '$syllable-$word';
}

/// Una carta del juego de memoria: la sílaba o el dibujo de su pareja.
@immutable
class MemoryCard {
  const MemoryCard({required this.pair, required this.isImage});

  final MemoryPair pair;
  final bool isImage;

  /// Lo que se dice al destaparla.
  String get spoken => isImage ? pair.word : pair.syllable;

  @override
  String toString() => isImage ? '[$spoken]' : spoken;
}

/// Destapa cartas de dos en dos y junta cada sílaba con su dibujo.
class MemoryActivity extends Activity {
  const MemoryActivity({required this.cards});

  /// Cartas ya barajadas (dos por pareja).
  final List<MemoryCard> cards;

  int get pairCount => cards.length ~/ 2;

  @override
  String toString() => 'Memory($cards)';
}

/// Arma la palabra ordenando sus sílabas.
class BuildWordActivity extends Activity {
  const BuildWordActivity({required this.word, required this.syllables});

  final String word;
  final List<String> syllables;

  @override
  String toString() => 'BuildWord($word,$syllables)';
}

/// Ordena las palabras de la frase.
class OrderSentenceActivity extends Activity {
  const OrderSentenceActivity({required this.sentence});

  final String sentence;

  List<String> get words => sentence.split(' ');

  @override
  String toString() => 'OrderSentence($sentence)';
}

/// Repasa [text] con el dedo: una sílaba, una palabra o una frase corta.
class TraceActivity extends Activity {
  const TraceActivity({required this.text, this.sentence});

  final String text;

  /// Frase del nivel que se escucha al terminar (null si no tiene frases).
  final String? sentence;

  @override
  String toString() => 'Trace($text,$sentence)';
}

/// Clave estable por tipo de actividad (para tutoriales vistos, historial).
String activityTypeKey(Activity a) => switch (a) {
      LookActivity() => 'look',
      LearnActivity() => 'learn',
      SyllableListenActivity() => 'syllable',
      RepeatActivity() => 'repeat',
      ImageToWordActivity() => 'image',
      MemoryActivity() => 'memory',
      BuildWordActivity() => 'build',
      OrderSentenceActivity() => 'sentence',
      TraceActivity() => 'trace',
    };
