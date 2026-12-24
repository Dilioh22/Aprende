// Dibuja las letras 3D: una hoja de 4x3 cuadros por letra, en grises. La app
// les da el color (lib/core/letras/letras_3d.dart).
//   node letras.mjs                     todas, en app/assets/letras
//   node letras.mjs --hoja hoja.png     solo el primer cuadro de cada una
import { mkdirSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { activos, arg, cierra, dibuja, ffmpeg } from './taller.mjs';

const minusculas = 'abcdefghijklmnopqrstuvwxyzñáéíóúü';
const letras = arg('letras', minusculas + minusculas.toUpperCase()), hoja = arg('hoja'), LADO = 160;
const fotos = hoja && ffmpeg(LADO * 4, LADO * 3, 1, ['-vf', `scale=320:-1,tile=8x${Math.ceil([...letras].length / 8)}:color=gray`, '-frames:v', '1', hoja]);
let total = 0;
mkdirSync(join(activos, 'letras'), { recursive: true });
const r = await dibuja('letras.html', { letras, lado: LADO }, async ({ n }, datos) => {
  if (fotos) { fotos.stdin.write(datos); return; }
  const f = join(activos, 'letras', `u${n}.webp`);
  const p = ffmpeg(LADO * 4, LADO * 3, 1, ['-c:v', 'libwebp', '-pix_fmt', 'yuva420p', '-quality', '80', '-compression_level', '6', '-frames:v', '1', f]);
  p.stdin.write(datos); await cierra(p); total += statSync(f).size;
});
if (fotos) await cierra(fotos);
if (r !== 'ok') { console.error(r); process.exit(1); }
if (!hoja) console.log(`${[...letras].length} letras, ${(total / 1024).toFixed(0)} KB`);
