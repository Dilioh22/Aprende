import 'package:silabilandia/core/mascot/lalo_mood.dart';

/// Lo que hace la figura del nivel en cada momento de la lección.
enum FiguraEstado { saludo, reposo, acierto, animo, fiesta }

/// Traduce el ánimo de Lalo (que la lección ya calcula) al estado de la figura.
FiguraEstado figuraEstadoDeMood(LaloMood mood, {bool terminado = false}) {
  if (terminado) return FiguraEstado.fiesta;
  return switch (mood) {
    LaloMood.happy => FiguraEstado.acierto,
    LaloMood.sad => FiguraEstado.animo,
    LaloMood.idle || LaloMood.thinking => FiguraEstado.reposo,
  };
}
