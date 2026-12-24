/// Dibujos de palabras que ya tienen versión 3D animada (niveles de vocales,
/// M y P). Salen de `tools/gen_figuras_3d/palabras.js`.
const Set<String> kPalabras3d = {
  'ama', 'amo', 'anillo', 'aran_tildea', 'aro', 'elefante', 'enano', //
  'escoba', 'gema', 'iglesia', 'iman', 'isla', 'loma', 'mama', 'manzana',
  'mapa', 'ojo', 'olla', 'papa', 'pipa', 'pomo', 'pulpo', 'puma', 'tomate',
  'un_tildea', 'uno', 'uva',
};

/// Palabras que son un personaje: usan su saludo.
const Map<String, String> kPalabrasPersonaje = {'oso': 'v', 'sapo': 's'};

/// Clip 3D del dibujo original [ruta], o null si aún no tiene.
String? palabra3d(String ruta) {
  final nombre = ruta.split('/').last.split('.').first;
  final nivel = kPalabrasPersonaje[nombre];
  if (nivel != null) return 'assets/figuras/$nivel/saludo.webp';
  return kPalabras3d.contains(nombre)
      ? 'assets/palabras3d/$nombre.webp'
      : null;
}
