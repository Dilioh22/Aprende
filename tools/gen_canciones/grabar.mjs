// Graba con la voz del juego cada verso ENTERO de las canciones, para que las
// sílabas salgan enlazadas como al hablar. `generar.py` les pone la melodía.
// Uso:  cd tools/gen_voz && npm ci && node ../gen_canciones/grabar.mjs
// Escribe voz/<clave>.mp3 y voz/versos.json (cuándo suena cada palabra).
// Las series de sílabas se graban además con tilde ("blá blé blí"): sin ella, la
// voz deletrea algunas.
import { createRequire } from 'node:module';
import { existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const aquí = dirname(fileURLToPath(import.meta.url));
const require = createRequire(join(aquí, '..', 'gen_voz', 'package.json'));
const { MsEdgeTTS, OUTPUT_FORMAT } = await import(pathToFileURL(require.resolve('msedge-tts')).href);
const { limites } = await import('../gen_voz/tiempos.mjs');

const VOZ = process.env.VOZ ?? 'es-MX-DaliaNeural';
const salida = join(aquí, 'voz');
mkdirSync(salida, { recursive: true });

const { canciones } = JSON.parse(readFileSync(join(aquí, 'partituras.json'), 'utf8'));
const textos = new Set();
for (const { letra } of canciones.flatMap((c) => c.versos)) {
  const t = letra.replaceAll('-', '').replace(/[.,]$/, '').toLowerCase();
  const seguido = t.replaceAll(',', '');
  textos.add(seguido);
  if (t.includes(',')) textos.add(seguido.replace(/[aeiou]/g, (v) => 'áéíóú'['aeiou'.indexOf(v)]));
}

const clave = (t) =>
  (/^\S*[áéíóú]\S*( \S*[áéíóú]\S*)+$/.test(t) ? 'tilde_' : '') +
  t.normalize('NFD').replace(/[^a-z ]/g, '').trim().replace(/\s+/g, '_');

const nuevo = async () => {
  const tts = new MsEdgeTTS();
  await tts.setMetadata(VOZ, OUTPUT_FORMAT.AUDIO_24KHZ_96KBITRATE_MONO_MP3, {
    wordBoundaryEnabled: true,
  });
  return tts;
};

let tts = await nuevo();
const rutaVersos = join(salida, 'versos.json');
const versos = existsSync(rutaVersos) ? JSON.parse(readFileSync(rutaVersos, 'utf8')) : {};
const fallos = [];
for (const texto of textos) {
  const k = clave(texto);
  const archivo = join(salida, `${k}.mp3`);
  if (versos[k] && existsSync(archivo) && statSync(archivo).size > 500) continue;
  let hecho = false;
  for (let i = 0; i < 3 && !hecho; i++) {
    try {
      const { audioStream, metadataStream } = tts.toStream(texto, { rate: '-30%', pitch: '+10%' });
      const audio = [];
      const avisos = [];
      metadataStream?.on('data', (d) => avisos.push(d));
      for await (const d of audioStream) audio.push(d);
      const mp3 = Buffer.concat(audio);
      if (mp3.length < 500) throw new Error('vacío');
      writeFileSync(archivo, mp3);
      versos[k] = { texto, avisos: limites(avisos) };
      hecho = true;
    } catch (e) {
      console.log(`  reintento ${k}: ${e.message}`);
      tts.close();
      tts = await nuevo();
    }
  }
  if (!hecho) fallos.push(texto);
}
tts.close();
writeFileSync(rutaVersos, JSON.stringify(versos, null, 1) + '\n');
console.log(`listo: ${Object.keys(versos).length} versos, ${fallos.length} fallos`, fallos);
