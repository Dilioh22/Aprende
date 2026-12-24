// Cuándo empieza cada palabra de una página de cuento, para iluminarla.

/** Junta los avisos de palabra del servicio: [{ inicio (ms), texto }]. */
export function limites(trozos) {
  return trozos
    .flatMap((t) => JSON.parse(t.toString()).Metadata ?? [])
    .filter((m) => m.Type === 'WordBoundary')
    .map((m) => ({ inicio: m.Data.Offset / 10000, texto: m.Data.text?.Text ?? '' }));
}

/**
 * Milisegundo en que empieza cada palabra de `texto` en el clip ya recortado.
 * `aire` son los ms de silencio que deja el recorte antes de la primera. Si el
 * servicio no avisó una vez por palabra, se reparte la duración según las letras.
 */
export function tiemposDePalabras(texto, avisos, duracionMs, aire = 100) {
  const palabras = texto.split(' ');
  if (avisos.length === palabras.length) {
    return avisos.map((a) => Math.round(a.inicio - avisos[0].inicio + aire));
  }
  const pesos = palabras.map((p) => p.replace(/[^\p{L}]/gu, '').length + 1);
  const total = pesos.reduce((a, b) => a + b, 0);
  let t = aire;
  return pesos.map((p) => {
    const inicio = Math.round(t);
    t += ((duracionMs - aire - 150) * p) / total;
    return inicio;
  });
}
