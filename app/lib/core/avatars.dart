/// Avatares disponibles para un jugador (clave guardada en la base → emoji).
const avatars = <String, String>{
  'lalo': '🦉',
  'gato': '🐱',
  'perro': '🐶',
  'conejo': '🐰',
  'osito': '🐻',
  'rana': '🐸',
};

/// Emoji de un avatar; si la clave no existe devuelve un rostro neutro.
String avatarEmoji(String key) => avatars[key] ?? '🙂';
