import 'package:silabilandia/domain/book.dart';

/// Frases amables de las lecciones. Las que se dicen en voz alta deben estar
/// también en `tools/gen_voz/textos_fijos.json` (lo comprueba
/// `audio_coverage_test`).
const kTryAgain = 'Casi, inténtalo otra vez';

/// Mensaje del globo al acertar (solo se muestra, no se dice).
const kWellDone = '¡Muy bien!';

/// Pregunta al querer salir de una lección sin terminar (se dice en voz alta).
const kExitQuestion = '¿Quieres salir?';

/// Aviso al tocar un nivel bloqueado en el mapa (se muestra y se dice).
const kLockedLevel = 'Primero termina el nivel de antes';

/// Pregunta al crear un jugador (se dice en voz alta).
const kAskName = '¿Cómo te llamas?';

/// Instrucción antes de trazar la sílaba, palabra o frase con el dedo (se dice).
const kCopyIt = 'Ahora cópiala';

/// Instrucción hablada de Aprende (turno de sílaba) y de Escucha y toca.
const kListenTapSyllable = 'Escucha y toca la sílaba correcta';

/// Instrucción hablada de Aprende (turno de palabra).
const kTapWord = 'Toca la palabra correcta';

/// Instrucción hablada de Ordena la frase.
const kListenOrderSentence = 'Escucha y ordena la frase';

/// Instrucción hablada de Arma la palabra.
const kOrderWord = 'Ordena la palabra';

/// Instrucción hablada de la pizarra de letras.
const kBuildWord = 'Arma la palabra';

/// Lo que se dice al terminar una ronda de la pizarra.
const kCongratulations = 'Felicitaciones';

/// Instrucción hablada del juego de memoria.
const kFindPairs = 'Busca las parejas';

/// Instrucción hablada de Repite y escúchate.
const kListenRepeat = 'Escucha y repite';

/// Globo mientras se graba la voz del niño (solo se muestra).
const kListeningToYou = '¡Te escucho!';

/// Globo al oír las dos voces (solo se muestra): compara él, nadie corrige.
const kCompareVoices = '¿Suenan igual?';

/// Aviso para el adulto si no se puede grabar (solo se muestra).
const kMicOff =
    'No pude usar el micrófono. Un adulto puede darle permiso en los ajustes '
    'del teléfono.';

// Esperas entre la instrucción hablada y el objetivo: speak() corta el audio
// anterior, así que el objetivo se dice cuando termina el clip de la
// instrucción. Duración medida con ffprobe + ~300 ms de margen.

/// 'Escucha y toca la sílaba correcta' dura 2,77 s.
const kListenTapSyllableWait = Duration(milliseconds: 3100);

/// 'Toca la palabra correcta' dura 1,90 s.
const kTapWordWait = Duration(milliseconds: 2200);

/// 'Escucha y ordena la frase' dura 2,17 s.
const kListenOrderSentenceWait = Duration(milliseconds: 2500);

/// 'Ordena la palabra' dura 1,61 s.
const kOrderWordWait = Duration(milliseconds: 1950);

/// 'Ahora cópiala' dura 1,56 s.
const kCopyItWait = Duration(milliseconds: 1900);

/// 'Escucha y repite' dura 1,67 s.
const kListenRepeatWait = Duration(milliseconds: 2000);

/// La sílaba más larga ('um') dura 1,13 s.
const kSyllableWait = Duration(milliseconds: 1400);

/// Cartel de los ejercicios de práctica (solo se muestra).
const kPracticing = '¡Practicamos!';

/// Qué se cierra al terminar un nivel.
enum LevelClosing { none, world, book }

/// Qué cierra [level] si el siguiente nivel es [next] (null = el último).
LevelClosing closingOf(Level level, Level? next) => next == null
    ? LevelClosing.book
    : (next.mundo != level.mundo ? LevelClosing.world : LevelClosing.none);

/// Mensaje cálido del final de nivel según las estrellas (se muestra).
String resultMessage(int stars) => switch (stars) {
  >= 3 => '¡Perfecto, campeón!',
  2 => '¡Qué bien lo hiciste!',
  _ => '¡Muy bien!',
};

/// Mensaje al cerrar un mundo o el libro (null si no se cierra nada).
String? closingMessage(LevelClosing closing) => switch (closing) {
  LevelClosing.none => null,
  LevelClosing.world => '¡Terminaste este mundo!',
  LevelClosing.book => '¡Terminaste el libro!',
};

String _starsSaid(int stars) => switch (stars) {
  >= 3 => 'Ganaste tres estrellas',
  2 => 'Ganaste dos estrellas',
  _ => 'Ganaste una estrella',
};

/// Frase completa que se dice al terminar un nivel (una por cada caso: hay un
/// audio por frase).
String resultSpeech(int stars, LevelClosing closing) =>
    '${closingMessage(closing) ?? resultMessage(stars)} ${_starsSaid(stars)}';

/// Las nueve frases posibles de [resultSpeech] (para generar los audios).
List<String> allResultSpeech() => [
  for (final c in LevelClosing.values)
    for (var s = 1; s <= 3; s++) resultSpeech(s, c),
];
