import 'package:silabilandia/domain/book.dart';

/// Primera palabra del nivel que tiene imagen, o null si ninguna.
String? levelIconWord(Level level, Map<String, String> imagenes) {
  for (final w in level.palabrasConImagen) {
    if (imagenes.containsKey(w)) return w;
  }
  return null;
}
