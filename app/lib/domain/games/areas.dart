/// Áreas entre las que un adulto elige en qué enfocarse primero. Las demás
/// siguen abiertas: solo cambia lo que el inicio muestra arriba.
enum Area {
  letras('Letras', '/'),
  escritura('Escritura', '/trazar'),
  numeros('Números', '/matematicas?mundo=1'),
  conteo('Conteo', '/matematicas?mundo=2'),
  matematicas('Matemáticas básicas', '/matematicas?mundo=5'),
  logica('Lógica', '/juegos/logica'),
  rompecabezas('Rompecabezas', '/juegos/rompecabezas'),
  memoria('Memoria', '/juegos/memoria'),
  emociones('Emociones', '/juegos/emociones'),
  creatividad('Creatividad', '/crear');

  const Area(this.title, this.route);

  final String title;
  final String route;

  static const maxChosen = 3;

  /// Lo guardado como "memoria,logica" (ignora lo que ya no exista).
  static List<Area> parse(String? saved) => [
    for (final name in (saved ?? '').split(',')) ?values.asNameMap()[name],
  ];
}
