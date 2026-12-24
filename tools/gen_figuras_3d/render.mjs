// Dibuja los personajes 3D y los guarda como WebP animados.
//   node render.mjs                         los clips de los 45 niveles en app/assets/figuras
//   node render.mjs --niveles s,l           solo esos niveles
//   node render.mjs --hoja hoja.png [--muestras 6] [--niveles m] [--estados saludo]
//                                           solo una hoja de fotos para revisar
// Usa Chrome o Edge (CHROME=ruta para otro) y ffmpeg con libwebp.
import { createServer } from 'node:http';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { existsSync, mkdtempSync, readFileSync, rmSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, extname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { ELENCO } from './elenco.js';
import { ESTADOS, PERSONAJES } from './poses.js';

const aqui = dirname(fileURLToPath(import.meta.url));
const arg = (n, d) => { const i = process.argv.indexOf(`--${n}`); return i < 0 ? d : process.argv[i + 1]; };
const px = +arg('px', 320), calidad = arg('calidad', '72'), hoja = arg('hoja');
const niveles = arg('niveles', [...Object.keys(PERSONAJES), ...Object.keys(ELENCO)].join()).split(',');
const estados = arg('estados', Object.keys(ESTADOS).join()).split(',');
const muestras = hoja ? +arg('muestras', 6) : 0;
const columnas = +arg('columnas', muestras || 1);
const chrome = [process.env.CHROME, 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', '/usr/bin/google-chrome'].find((r) => r && existsSync(r));
if (!chrome) throw Error('No encuentro Chrome ni Edge; indica la ruta en CHROME');

const ffmpeg = (entrada, salida) => spawn('ffmpeg', ['-loglevel', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba',
  '-s', `${px}x${px}`, ...entrada, '-i', '-', ...salida], { stdio: ['pipe', 'inherit', 'inherit'] });
const cierra = async (p) => { p.stdin.end(); const [c] = await once(p, 'close'); if (c) throw Error(`ffmpeg terminó con ${c}`); };
let actual = null, clave = '';
const comprimiendo = new Set(); // clips en curso: comprimir es lo lento, van hasta 5 a la vez
const fotos = hoja ? ffmpeg(['-r', '1'], ['-vf', `tile=${columnas}x${Math.ceil(muestras * niveles.length * estados.length / columnas)}:color=0xCFEBFF`, '-frames:v', '1', hoja]) : null;

const tipos = { '.html': 'text/html', '.js': 'text/javascript', '.glsl': 'text/plain' };
let fin; const terminado = new Promise((r) => { fin = r; });
const srv = createServer(async (req, res) => {
  try {
    const url = new URL(req.url, 'http://x');
    if (req.method === 'GET') {
      const f = join(aqui, url.pathname.replace(/[^\w.]/g, ''));
      if (!tipos[extname(f)] || !existsSync(f)) return res.writeHead(404).end();
      return res.writeHead(200, { 'content-type': tipos[extname(f)] }).end(readFileSync(f));
    }
    const trozos = []; for await (const t of req) trozos.push(t);
    const datos = Buffer.concat(trozos);
    if (url.pathname === '/fin') { res.end(); return fin(datos.toString()); }
    const [n, e, i, de] = ['n', 'e', 'i', 'de'].map((k) => url.searchParams.get(k));
    if (fotos) { fotos.stdin.write(datos); return res.end(); }
    if (+i === 0) {
      while (comprimiendo.size >= 5) await Promise.race(comprimiendo);
      clave = join(aqui, '../../app/assets/figuras', n, `${e}.webp`);
      actual = ffmpeg(['-r', `${ESTADOS[e].fps}`], ['-c:v', 'libwebp_anim', '-pix_fmt', 'yuva420p', '-quality', calidad,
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
    res.end();
  } catch (err) { res.writeHead(500).end(); fin(String(err.stack || err)); }
}).listen(0, '127.0.0.1');
await once(srv, 'listening');
const perfil = mkdtempSync(join(tmpdir(), 'figuras3d-'));
const nav = spawn(chrome, ['--headless=new', `--user-data-dir=${perfil}`, '--no-first-run', '--no-default-browser-check',
  '--disable-gpu-watchdog', '--ignore-gpu-blocklist',
  `http://127.0.0.1:${srv.address().port}/pagina.html?px=${px}&muestras=${muestras}&niveles=${encodeURIComponent(niveles)}&estados=${estados}`], { stdio: 'ignore' });
nav.on('exit', () => fin('el navegador se cerró antes de terminar'));
const r = await terminado;
nav.kill(); await Promise.all(comprimiendo); if (fotos) await cierra(fotos);
srv.close(); srv.closeAllConnections();
await new Promise((ok) => setTimeout(ok, 800));
try { rmSync(perfil, { recursive: true, force: true, maxRetries: 5 }); } catch { /* el sistema lo limpia */ }
if (r !== 'ok') { console.error(r); process.exit(1); }
