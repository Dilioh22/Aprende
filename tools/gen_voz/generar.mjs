// Genera los audios de voz de Silabilandia (una sola vez, idempotente).
// Uso:  node generar.mjs            (voz por defecto es-MX-DaliaNeural)
//       VOZ=es-CO-SalomeNeural node generar.mjs
//       FORZAR=1 node generar.mjs   (regenera aunque el archivo exista)
// Escribe app/assets/audio/<clave>.mp3 y app/assets/audio/index.json.
// La clave debe ser idéntica a `audioKey` de app/lib/core/speech/audio_key.dart.
import { MsEdgeTTS, OUTPUT_FORMAT } from 'msedge-tts';
import { spawnSync } from 'node:child_process';
import {
  createWriteStream,
  existsSync,
  mkdirSync,
  readFileSync,
  statSync,
  unlinkSync,
  writeFileSync,
} from 'node:fs';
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
  const palabras = new Set();
  for (const n of libro.niveles) {
    for (const s of n.silabas ?? []) silabas.add(s);
    for (const p of n.palabras ?? []) palabras.add(p);
    for (const f of n.frases ?? []) {
      textos.add(f);
      for (const w of f.split(/\s+/)) palabras.add(w);
    }
  }
  const porClave = new Map();
  // Prioridad: sílaba > palabra > frase/texto fijo (si una clave es varias cosas, gana la primera).
  for (const [conjunto, tipo] of [
    [silabas, 'silaba'],
    [palabras, 'palabra'],
    [textos, 'frase'],
  ]) {
    for (const t of conjunto) {
      const k = audioKey(t);
      if (k && !porClave.has(k)) porClave.set(k, { texto: t, tipo });
    }
  }
  return porClave;
}

// Variante "exclama": sílabas y palabras sueltas con entonación viva ("¡ma!", "¡uva!").
// Más lentas que antes: a velocidad normal se pasaban muy rápido para un niño.
const PROSODIA = {
  silaba: { rate: '-40%', pitch: '+8%' },
  palabra: { rate: '-30%', pitch: '+8%' },
};

function ssml(texto, tipo) {
  const limpio = texto.replace(/[.,;:!?¡¿"«»]/g, '').trim();
  const { rate, pitch } = PROSODIA[tipo];
  return (
    `<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="es-MX">` +
    `<voice name="${VOZ}"><prosody rate="${rate}" pitch="${pitch}">¡${limpio}!</prosody></voice></speak>`
  );
}

/**
 * Quita el silencio inicial (~0,2 s) y el relleno final (~1,2 s) que trae el servicio,
 * y deja 100 ms de aire al inicio (para que el teléfono no se coma el arranque) y 150 ms al final.
 * Requiere ffmpeg en el PATH.
 */
function recortar(entrada, salidaMp3) {
  const filtro =
    // Inicio: recorta el silencio. Final: se invierte el audio, se recorta "su inicio" y se
    // vuelve a invertir (así no se corta ninguna pausa interna de las frases).
    'silenceremove=start_periods=1:start_threshold=-38dB:start_silence=0,' +
    'areverse,silenceremove=start_periods=1:start_threshold=-38dB:start_silence=0.12,areverse,' +
    'adelay=100:all=1,apad=pad_dur=0.15';
  const r = spawnSync(
    'ffmpeg',
    ['-y', '-v', 'error', '-i', entrada, '-af', filtro, '-ar', '24000', '-ac', '1', '-b:a', '48k', salidaMp3],
    { encoding: 'utf8' },
  );
  if (r.status !== 0) throw new Error(`ffmpeg falló: ${r.stderr || r.error}`);
}

function escribir(tts, { texto, tipo }, archivo) {
  const crudo = `${archivo}.crudo`;
  return new Promise((ok, mal) => {
    const { audioStream } =
      tipo === 'frase'
        ? tts.toStream(texto, { rate: '-15%', pitch: '+5%' })
        : tts.rawToStream(ssml(texto, tipo));
    const out = createWriteStream(crudo);
    audioStream.pipe(out);
    out.on('finish', ok);
    out.on('error', mal);
    audioStream.on('error', mal);
  }).then(() => {
    try {
      recortar(crudo, archivo);
    } finally {
      unlinkSync(crudo);
    }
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
  // SOLO=silaba|palabra|frase: con FORZAR=1 regenera únicamente ese tipo; sin SOLO, todo.
  const forzar = FORZAR && (!process.env.SOLO || process.env.SOLO === texto.tipo);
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
