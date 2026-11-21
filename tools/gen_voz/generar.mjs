// Genera los audios de voz de Silabilandia (una sola vez, idempotente).
// Uso:  node generar.mjs            (voz por defecto es-MX-DaliaNeural)
//       VOZ=es-CO-SalomeNeural node generar.mjs
//       FORZAR=1 node generar.mjs   (regenera aunque el archivo exista)
// Escribe app/assets/audio/<clave>.mp3 y app/assets/audio/index.json.
// La clave debe ser idéntica a `audioKey` de app/lib/core/speech/audio_key.dart.
import { MsEdgeTTS, OUTPUT_FORMAT } from 'msedge-tts';
import { createWriteStream, existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const aquí = dirname(fileURLToPath(import.meta.url));
const raíz = join(aquí, '..', '..');
const salida = join(raíz, 'app', 'assets', 'audio');
const VOZ = process.env.VOZ ?? 'es-MX-DaliaNeural';
const FORZAR = process.env.FORZAR === '1';

const MAPA = { á: 'a', é: 'e', í: 'i', ó: 'o', ú: 'u', ü: 'u', ñ: 'ny' };

/** Misma regla que `audioKey` en Dart. */
export function audioKey(texto) {
  let s = texto.toLowerCase();
  s = s.replace(/[áéíóúüñ]/g, (c) => MAPA[c]);
  s = s.replace(/[^a-z0-9 ]/g, ' ');
  return s.trim().split(/\s+/).filter(Boolean).join('_');
}

function recolectar() {
  const textos = new Set(JSON.parse(readFileSync(join(aquí, 'textos_fijos.json'), 'utf8')));
  const libro = JSON.parse(
    readFileSync(join(raíz, 'app', 'assets', 'books', 'nacho', 'niveles.json'), 'utf8'),
  );
  const silabas = new Set();
  for (const n of libro.niveles) {
    for (const s of n.silabas ?? []) silabas.add(s);
    for (const p of n.palabras ?? []) textos.add(p);
    for (const f of n.frases ?? []) {
      textos.add(f);
      for (const w of f.split(/\s+/)) textos.add(w);
    }
  }
  const porClave = new Map();
  // Las sílabas van primero: si una clave es sílaba y palabra a la vez, gana la sílaba.
  for (const t of silabas) {
    const k = audioKey(t);
    if (k && !porClave.has(k)) porClave.set(k, { texto: t, silaba: true });
  }
  for (const t of textos) {
    const k = audioKey(t);
    if (k && !porClave.has(k)) porClave.set(k, { texto: t, silaba: false });
  }
  return porClave;
}

/** Las sílabas sueltas suenan mejor con entonación viva: "¡ma!" (variante "exclama"). */
function ssmlSilaba(texto) {
  return (
    `<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="es-MX">` +
    `<voice name="${VOZ}"><prosody rate="-25%" pitch="+8%">¡${texto}!</prosody></voice></speak>`
  );
}

function escribir(tts, { texto, silaba }, archivo) {
  return new Promise((ok, mal) => {
    const { audioStream } = silaba
      ? tts.rawToStream(ssmlSilaba(texto))
      : tts.toStream(texto, { rate: '-15%', pitch: '+5%' });
    const out = createWriteStream(archivo);
    audioStream.pipe(out);
    out.on('finish', ok);
    out.on('error', mal);
    audioStream.on('error', mal);
  });
}

mkdirSync(salida, { recursive: true });
const claves = recolectar();
console.log(`${claves.size} textos, voz ${VOZ}`);
let tts = new MsEdgeTTS();
await tts.setMetadata(VOZ, OUTPUT_FORMAT.AUDIO_24KHZ_48KBITRATE_MONO_MP3);

const índice = {};
let nuevos = 0;
const fallos = [];
for (const [clave, texto] of [...claves].sort((a, b) => a[0].localeCompare(b[0]))) {
  const archivo = join(salida, `v_${clave}.mp3`);
  const existe = existsSync(archivo) && statSync(archivo).size > 500;
  // SOLO=silabas: con FORZAR=1 regenera únicamente las sílabas, el resto queda como está.
  const forzar = FORZAR && (process.env.SOLO !== 'silabas' || texto.silaba);
  if (!existe || forzar) {
    let hecho = false;
    for (let intento = 1; intento <= 3 && !hecho; intento++) {
      try {
        await escribir(tts, texto, archivo);
        hecho = statSync(archivo).size > 500;
      } catch {
        tts.close();
        tts = new MsEdgeTTS();
        await tts.setMetadata(VOZ, OUTPUT_FORMAT.AUDIO_24KHZ_48KBITRATE_MONO_MP3);
      }
    }
    if (!hecho) {
      fallos.push(texto.texto);
      continue;
    }
    nuevos++;
    if (nuevos % 50 === 0) console.log(`  ${nuevos} generados...`);
  }
  índice[clave] = `v_${clave}.mp3`;
}
tts.close();
writeFileSync(join(salida, 'index.json'), JSON.stringify(índice, null, 1) + '\n');
console.log(`listo: ${Object.keys(índice).length} en el índice, ${nuevos} nuevos, ${fallos.length} fallos`);
if (fallos.length) console.log('fallaron:', fallos.join(' | '));
