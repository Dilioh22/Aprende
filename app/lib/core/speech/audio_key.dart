const _mapa = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  'ñ': 'ny',
};

/// Nombre de archivo (sin extensión) del audio de un texto: minúsculas, sin
/// tildes ni signos, palabras unidas con `_`. Debe coincidir con `audioKey` de
/// `tools/gen_voz/generar.mjs`, que genera los archivos.
String audioKey(String text) {
  final sinTildes = text.toLowerCase().replaceAllMapped(
    RegExp('[áéíóúüñ]'),
    (m) => _mapa[m[0]]!,
  );
  return sinTildes
      .replaceAll(RegExp('[^a-z0-9 ]'), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .join('_');
}
