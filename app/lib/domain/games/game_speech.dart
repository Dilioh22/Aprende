import 'package:silabilandia/domain/games/areas.dart';
import 'package:silabilandia/domain/games/emotion.dart';
import 'package:silabilandia/domain/games/game_generator.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/games/letter_names.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/domain/math/number_words.dart';

// Las frases que se dicen en Juegos, Crear y Trazar. Cada frase tiene su
// audio: al cambiar o agregar una, `flutter test test/game_speech_test.dart`
// avisa cuáles faltan.

const kGames = 'Juegos';
const kChooseGame = '¿A qué quieres jugar?';
const kPutTogether = 'Arma el dibujo';
const kWhatNext = '¿Qué sigue?';
const kWhichShadow = '¿Cuál es su sombra?';
const kWhichOdd = '¿Cuál no es igual a los demás?';
const kWhichOther = '¿Cuál no va con los demás?';
const kWhichLetter = '¿Con qué letra empieza?';
const kFeelsLikeThat = 'Sí, se puede sentir así';
const kCreate = 'Crear';
const kChooseCreate = '¿Qué quieres crear?';
const kScene = 'Mi escena';
const kDraw = 'Dibujo libre';
const kPaint = 'Colorear';
const kWorks = 'Mis obras';
const kSaved = 'Tu obra quedó guardada';
const kTrace = 'Trazar';
const kChooseTrace = 'Elige qué quieres trazar';
const kTraceIt = 'Repasa con el dedo';

String saySort(SortBy by) => switch (by) {
  SortBy.color => 'Pon cada uno con los de su color',
  SortBy.forma => 'Pon cada uno con los de su forma',
  SortBy.tamano => 'Separa los grandes y los pequeños',
  SortBy.grupo => 'Separa las frutas y los animales',
};

String sayPickFace(Emotion e) => 'Toca la cara ${e.face}';

String saySituation(Situation s) => '${s.text}. ¿Cómo se siente?';

/// Todas las frases, para comprobar y generar los audios.
Set<String> allGameSpeech() => {
  kGames,
  kChooseGame,
  kPutTogether,
  kWhatNext,
  kWhichShadow,
  kWhichOdd,
  kWhichOther,
  kWhichLetter,
  kFeelsLikeThat,
  kCreate,
  kChooseCreate,
  kScene,
  kDraw,
  kPaint,
  kWorks,
  kSaved,
  kTrace,
  kChooseTrace,
  kTraceIt,
  for (final g in Game.values) g.title,
  for (final a in Area.values) a.title,
  for (final by in SortBy.values) saySort(by),
  for (final item in MathItem.values) item.singular,
  for (final l in kLetterNames.keys) sayLetter(l),
  for (final w in kLetterWords) w.word,
  for (final p in kPuzzlePictures) p.word,
  for (final e in Emotion.values) ...[e.face, e.meet, sayPickFace(e)],
  for (final s in kSituations) saySituation(s),
  for (var n = 0; n <= 10; n++) numberWord(n),
};
