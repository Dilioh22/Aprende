// Dibuja las escenas en ciclo (portadas y dibujos de palabras) como WebP.
//   node escenas.mjs [--escenas mundo1,uva]            los clips, en app/assets
//   node escenas.mjs --escenas contar_pato         las figuras de contar (objetos.js)
//   node escenas.mjs --hoja hoja.png [--muestras 3]    solo fotos para revisar
import { mkdirSync, statSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { ESCENAS } from './escenas.js';
import { activos, arg, cierra, dibuja, ffmpeg } from './taller.mjs';

const calidad = arg('calidad', '72'), hoja = arg('hoja');
const escenas = arg('escenas', Object.keys(ESCENAS).join()).split(',');
const muestras = hoja ? +arg('muestras', 3) : 0, columnas = +arg('columnas', muestras || 1);
const comprimiendo = new Set();
let actual = null, archivo = '';
const { w, h } = ESCENAS[escenas[0]];
const fotos = hoja && ffmpeg(w, h, 1, ['-vf', `${arg('ancho') ? `scale=${arg('ancho')}:-1,` : ''}tile=${columnas}x${Math.ceil(muestras * escenas.length / columnas)}`, '-frames:v', '1', hoja]);
const r = await dibuja('escenas.html', { muestras, escenas }, async ({ n, i, de }, datos) => {
  if (fotos) { fotos.stdin.write(datos); return; }
  const e = ESCENAS[n];
  if (+i === 0) {
    while (comprimiendo.size >= 4) await Promise.race(comprimiendo);
    archivo = join(activos, e.salida); mkdirSync(dirname(archivo), { recursive: true });
    actual = ffmpeg(e.w, e.h, e.fps, e.hoja ? ['-vf', 'tile=4x3', '-c:v', 'libwebp', '-pix_fmt', 'yuva420p', '-quality', '82', '-compression_level', '6', '-frames:v', '1', archivo] : ['-c:v', 'libwebp_anim', '-pix_fmt', 'yuv420p', '-quality', calidad, '-compression_level', '4', '-loop', '0', archivo]);
  }
  actual.stdin.write(datos);
  if (+i === de - 1) {
    const f = archivo, tarea = cierra(actual).then(() => { comprimiendo.delete(tarea); console.log(`${n}: ${de} cuadros, ${(statSync(f).size / 1024).toFixed(0)} KB`); });
    comprimiendo.add(tarea);
  }
});
await Promise.all(comprimiendo); if (fotos) await cierra(fotos);
if (r !== 'ok') { console.error(r); process.exit(1); }
