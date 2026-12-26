/// Las seis emociones. Cada cara 3D está en `assets/emociones/` y sale de
/// `tools/gen_figuras_3d/emociones.js`.
enum Emotion {
  alegre(
    'alegre',
    'Está alegre. Cuando algo nos gusta, sonreímos',
  ),
  triste(
    'triste',
    'Está triste. Cuando estamos tristes, podemos llorar y pedir un abrazo',
  ),
  enojado(
    'enojada',
    'Está enojado. Cuando nos enojamos, podemos respirar despacio',
  ),
  asustado(
    'asustada',
    'Está asustado. Cuando algo nos da miedo, podemos buscar a un adulto',
  ),
  sorprendido(
    'sorprendida',
    'Está sorprendido. Pasó algo que no esperaba',
  ),
  tranquilo(
    'tranquila',
    'Está tranquilo. Respira despacio y se siente bien',
  );

  const Emotion(this.face, this.meet);

  /// Cómo es la cara: "enojada". Así vale igual para el niño, la niña y el
  /// gato.
  final String face;

  /// Lo que se dice al conocerla.
  final String meet;
}

/// Quién pone la cara.
enum EmotionActor {
  nino,
  nina,
  gato;

  String asset(Emotion e) => 'assets/emociones/${name}_${e.name}.webp';
}

/// Algo que pasa y cómo puede sentirse alguien. Casi siempre vale más de una
/// respuesta: no todos sentimos lo mismo.
class Situation {
  const Situation(this.text, this.picture, this.feels);

  final String text;

  /// Dibujo de `assets/palabras3d/`.
  final String picture;
  final Set<Emotion> feels;

  String get asset => 'assets/palabras3d/$picture.webp';
}

const kSituations = [
  Situation('Se le cayó el helado', 'helado', {
    Emotion.triste,
    Emotion.enojado,
  }),
  Situation('Hoy es su cumpleaños', 'pastel', {
    Emotion.alegre,
    Emotion.sorprendido,
  }),
  Situation('Escucha un trueno muy fuerte', 'rayo', {
    Emotion.asustado,
    Emotion.sorprendido,
  }),
  Situation('Le dieron un regalo', 'regalo', {
    Emotion.alegre,
    Emotion.sorprendido,
  }),
  Situation('Se le perdió su juguete', 'juguete', {
    Emotion.triste,
    Emotion.enojado,
    Emotion.asustado,
  }),
  Situation('Su mamá le da un abrazo', 'mama', {
    Emotion.alegre,
    Emotion.tranquilo,
  }),
  Situation('Escucha un cuento antes de dormir', 'libro', {
    Emotion.tranquilo,
    Emotion.alegre,
  }),
  Situation('Alguien le quitó la pelota', 'pelota', {
    Emotion.enojado,
    Emotion.triste,
  }),
  Situation('Una araña camina por su mano', 'aran_tildea', {
    Emotion.asustado,
    Emotion.sorprendido,
  }),
  Situation('Juega en el parque con sus amigos', 'parque', {Emotion.alegre}),
  Situation('Su perro está enfermo', 'perro', {
    Emotion.triste,
    Emotion.asustado,
  }),
  Situation('Un mago saca una paloma de su sombrero', 'mago', {
    Emotion.sorprendido,
    Emotion.alegre,
  }),
  Situation('Se apagó la luz de repente', 'foco', {
    Emotion.asustado,
    Emotion.sorprendido,
  }),
  Situation('Descansa en la hamaca', 'hamaca', {
    Emotion.tranquilo,
    Emotion.alegre,
  }),
];
