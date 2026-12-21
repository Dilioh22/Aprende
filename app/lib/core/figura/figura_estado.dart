import 'package:silabilandia/core/mascot/lalo_mood.dart';

/// Estados de la figura animada de un nivel (ver `LevelFigure`).
enum FiguraEstado {
  /// Saluda con la mano al entrar al nivel (una vez).
  saludo,

  /// Respira y parpadea mientras el niño piensa.
  reposo,

  /// Salta con los brazos arriba tras una respuesta correcta.
  acierto,

  /// Inclina la cabeza y anima tras un error (nunca castiga).
  animo,

  /// Baila al terminar el nivel.
  fiesta;

  /// Estado que corresponde al ánimo de la mascota en la lección.
  static FiguraEstado fromMood(LaloMood mood, {required bool finished}) =>
      switch (mood) {
        LaloMood.happy => finished ? fiesta : acierto,
        LaloMood.sad => animo,
        LaloMood.idle || LaloMood.thinking => reposo,
      };
}
