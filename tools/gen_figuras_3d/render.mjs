// Dibuja los personajes 3D y los guarda como WebP animados.
//   node render.mjs                         los clips de los 45 niveles en app/assets/figuras
//   node render.mjs --niveles s,l           solo esos niveles
//   node render.mjs --hoja hoja.png [--muestras 6] [--niveles m] [--estados saludo]
//                                           solo una hoja de fotos para revisar
// Usa Chrome o Edge (CHROME=ruta para otro) y ffmpeg con libwebp.
import { statSync } from 'node:fs';
import { join } from 'node:path';
import { ELENCO } from './elenco.js';
import { EMOCIONES, GENTE } from './emociones.js';
import { ESTADOS, PERSONAJES } from './poses.js';
import { activos, arg, cierra, dibuja, ffmpeg } from './taller.mjs';

const px = +arg('px', 320), calidad = arg('calidad', '72'), hoja = arg('hoja');
// --emociones: las caras de emociones.js en vez de los clips de los niveles.
const emociones = process.argv.includes('--emociones'), clips = emociones ? EMOCIONES : ESTADOS;
const niveles = arg('niveles', (emociones ? Object.keys(GENTE) : [...Object.keys(PERSONAJES), ...Object.keys(ELENCO)]).join()).split(',');
const estados = arg('estados', Object.keys(clips).join()).split(',');
const muestras = hoja ? +arg('muestras', 6) : 0;
const columnas = +arg('columnas', muestras || 1);
let actual = null, clave = '';
const comprimiendo = new Set(); // clips en curso: comprimir es lo lento, van hasta 5 a la vez
const fotos = hoja && ffmpeg(px, px, 1, ['-vf', `tile=${columnas}x${Math.ceil(muestras * niveles.length * estados.length / columnas)}:color=0xCFEBFF`, '-frames:v', '1', hoja]);
const r = await dibuja('pagina.html', { px, muestras, niveles, estados, emociones: emociones ? 1 : 0 }, async ({ n, e, i, de }, datos) => {
  if (fotos) { fotos.stdin.write(datos); return; }
  if (+i === 0) {
    while (comprimiendo.size >= 5) await Promise.race(comprimiendo);
    clave = emociones ? join(activos, 'emociones', `${n}_${e}.webp`) : join(activos, 'figuras', n, `${e}.webp`);
    actual = ffmpeg(px, px, clips[e].fps, ['-c:v', 'libwebp_anim', '-pix_fmt', 'yuva420p', '-quality', calidad,
      '-compression_level', '4', '-loop', '0', clave]);
  }
  actual.stdin.write(datos);
  if (+i === de - 1) {
    const archivo = clave;
    const tarea = cierra(actual).then(() => {
      comprimiendo.delete(tarea);
      console.log(`${n}/${e}: ${de} cuadros, ${(statSync(archivo).size / 1024).toFixed(0)} KB`);
    });
    comprimiendo.add(tarea);
  }
});
await Promise.all(comprimiendo); if (fotos) await cierra(fotos);
if (r !== 'ok') { console.error(r); process.exit(1); }
