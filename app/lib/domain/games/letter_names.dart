/// Nombre de cada letra, para decirlo en voz alta ("la letra eme").
const Map<String, String> kLetterNames = {
  'a': 'a', 'b': 'be', 'c': 'ce', 'd': 'de', 'e': 'e', 'f': 'efe', //
  'g': 'ge', 'h': 'hache', 'i': 'i', 'j': 'jota', 'k': 'ka', 'l': 'ele',
  'm': 'eme', 'n': 'ene', 'ñ': 'eñe', 'o': 'o', 'p': 'pe', 'q': 'cu',
  'r': 'erre', 's': 'ese', 't': 'te', 'u': 'u', 'v': 'uve', 'w': 'doble u',
  'x': 'equis', 'y': 'ye', 'z': 'zeta',
};

String sayLetter(String letter) =>
    'La letra ${kLetterNames[letter.toLowerCase()]}';
