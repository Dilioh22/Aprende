/// Dibujos de palabras con versión 3D animada: todos los de las lecciones.
/// Salen de `tools/gen_figuras_3d/palabras*.js`.
const Set<String> kPalabras3d = {
  'aguila', 'ala', 'ama', 'amo', 'anillo', 'aran_tildea', 'arena', 'arete', //
  'aro', 'arpa', 'arroyo', 'azucar', 'banco', 'bandera', 'barco', 'bata',
  'bate', 'bicicleta', 'blusa', 'bola', 'bombero', 'bosque', 'boton', 'brazo',
  'broche', 'bruja', 'brujula', 'burro', 'buzo', 'cabeza', 'cable', 'cabra',
  'cafe', 'calabaza', 'campana', 'campesino', 'can_tildea', 'cangrejo',
  'capa', 'cara', 'casa', 'cebolla', 'cerdo', 'cereza', 'chaqueta', 'chicle',
  'chocolate', 'choza', 'cine', 'cinta', 'clase', 'clavo', 'clima', 'coche',
  'cocina', 'cofre', 'collar', 'corona', 'crater', 'crema', 'cromo', 'cuadro',
  'cubo', 'dado', 'dama', 'doctor', 'drama', 'elefante', 'enano', 'escala',
  'escoba', 'escudo', 'estuche', 'examen', 'faro', 'flecha', 'fleco',
  'florecita', 'florero', 'foco', 'franela', 'freno', 'frutero', 'galleta',
  'gallina', 'gema', 'gemelo', 'gladiolo', 'goma', 'gotero', 'granero',
  'gruta', 'guiso', 'guitarra', 'gusano', 'haba', 'hada', 'hamaca', 'helado',
  'herradura', 'higo', 'hilo', 'humo', 'iglesia', 'iman', 'isla', 'jardin',
  'juguete', 'ladrillo', 'lago', 'laguna', 'lana', 'lapiz', 'leche',
  'lechuga', 'libro', 'lima', 'llave', 'lobo', 'loma', 'loro', 'luna',
  'madera', 'madrina', 'mago', 'maleta', 'mama', 'mani', 'mano', 'mantel',
  'manzana', 'mapa', 'marimba', 'mariposa', 'masa', 'mascara', 'mesa',
  'molino', 'moneda', 'mora', 'mosca', 'mosquito', 'moto', 'mueble', 'mula',
  'muro', 'naranja', 'nata', 'nave', 'nena', 'nene', 'niebla', 'nin_tildea',
  'nin_tildeo', 'ojo', 'olla', 'oxigeno', 'padre', 'pagina', 'pala', 'palo',
  'paloma', 'papa', 'parque', 'pastel', 'pasto', 'patin', 'pavo', 'payaso',
  'pelota', 'pepino', 'pera', 'perro', 'pescado', 'piedra', 'pin_tildea',
  'pino', 'pipa', 'piso', 'pito', 'placa', 'plato', 'playa', 'plaza', 'plomo',
  'pluma', 'pomo', 'poste', 'potro', 'pozo', 'prado', 'precio', 'primero',
  'primo', 'profesor', 'pueblo', 'pulpo', 'puma', 'queso', 'rana', 'rayo',
  'rata',
  'recreo',
  'regalo',
  'regla',
  'remo',
  'retrato',
  'roble',
  'ropa',
  'rosa',
  'ruleta', 'salero', 'sastre', 'seda', 'selva', 'sen_tildeora', 'soda',
  'sofa', 'soga', 'sombrero', 'sopa', 'suma', 'taladro', 'tambora', 'tapa',
  'techo', 'tecla', 'tela', 'telefono', 'templo', 'terraqueo', 'tiza',
  'tomate', 'torero', 'toro', 'torre', 'trapo', 'trineo', 'tuna', 'un_tildea',
  'uno', 'uva', 'vaso', 'ventana', 'vinagre', 'yate', 'yeso', 'yuca',
  'zapato',
};

/// Palabras que son un personaje: usan su saludo.
const Map<String, String> kPalabrasPersonaje = {
  'ballena': 'b',
  'dragon': 'dr',
  'estrella': 'es',
  'fresa': 'fr',
  'gato': 'g',
  'globo': 'gl',
  'grillo': 'gr',
  'hormiga': 'h',
  'llama': 'll',
  'nube': 'n',
  'oso': 'v',
  'pato': 'p',
  'planeta': 'pl',
  'raton': 'r',
  'rey': 'ey',
  'sapo': 's',
  'taxi': 'xi',
  'vaca': 'vv',
  'zorra': 'z',
};

/// Clip 3D del dibujo original [ruta], o null si aún no tiene.
String? palabra3d(String ruta) {
  final nombre = ruta.split('/').last.split('.').first;
  final nivel = kPalabrasPersonaje[nombre];
  if (nivel != null) return 'assets/figuras/$nivel/saludo.webp';
  return kPalabras3d.contains(nombre) ? 'assets/palabras3d/$nombre.webp' : null;
}
