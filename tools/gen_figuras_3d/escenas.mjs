// Dibuja las escenas en ciclo (portadas y dibujos de palabras) como WebP.
//   node escenas.mjs [--escenas mundo1,uva]            los clips, en app/assets
//   node escenas.mjs --hoja hoja.png [--muestras 3]    solo fotos para revisar
import { createServer } from 'node:http';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, extname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { ESCENAS } from './escenas.js';

const aqui = dirname(fileURLToPath(import.meta.url));
const arg = (n, d) => { const i = process.argv.indexOf(`--${n}`); return i < 0 ? d : process.argv[i + 1]; };
const calidad = arg('calidad', '72'), hoja = arg('hoja');
const escenas = arg('escenas', Object.keys(ESCENAS).join()).split(',');
const muestras = hoja ? +arg('muestras', 3) : 0, columnas = +arg('columnas', muestras || 1);
const chrome = [process.env.CHROME, 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', '/usr/bin/google-chrome'].find((r) => r && existsSync(r));
if (!chrome) throw Error('No encuentro Chrome ni Edge; indica la ruta en CHROME');
const ffmpeg = ({ w, h }, fps, salida) => spawn('ffmpeg', ['-loglevel', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba',
  '-s', `${w}x${h}`, '-r', `${fps}`, '-i', '-', ...salida], { stdio: ['pipe', 'inherit', 'inherit'] });
const cierra = async (p) => { p.stdin.end(); const [c] = await once(p, 'close'); if (c) throw Error(`ffmpeg terminó con ${c}`); };
const comprimiendo = new Set();
let actual = null, archivo = '';
const fotos = hoja ? ffmpeg(ESCENAS[escenas[0]], 1, ['-vf', `tile=${columnas}x${Math.ceil(muestras * escenas.length / columnas)}`, '-frames:v', '1', hoja]) : null;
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
    const [n, i, de] = ['n', 'i', 'de'].map((k) => url.searchParams.get(k));
    if (fotos) { fotos.stdin.write(datos); return res.end(); }
    if (+i === 0) {
      while (comprimiendo.size >= 4) await Promise.race(comprimiendo);
      archivo = join(aqui, '../../app/assets', ESCENAS[n].salida); mkdirSync(dirname(archivo), { recursive: true });
      actual = ffmpeg(ESCENAS[n], ESCENAS[n].fps, ['-c:v', 'libwebp_anim', '-pix_fmt', 'yuv420p', '-quality', calidad, '-compression_level', '4', '-loop', '0', archivo]);
    }
    actual.stdin.write(datos);
    if (+i === de - 1) {
      const f = archivo, tarea = cierra(actual).then(() => { comprimiendo.delete(tarea); console.log(`${n}: ${de} cuadros, ${(statSync(f).size / 1024).toFixed(0)} KB`); });
      comprimiendo.add(tarea);
    }
    res.end();
  } catch (err) { res.writeHead(500).end(); fin(String(err.stack || err)); }
}).listen(0, '127.0.0.1');
await once(srv, 'listening');
const perfil = mkdtempSync(join(tmpdir(), 'escenas3d-'));
const nav = spawn(chrome, ['--headless=new', `--user-data-dir=${perfil}`, '--no-first-run', '--no-default-browser-check', '--disable-gpu-watchdog', '--ignore-gpu-blocklist',
  `http://127.0.0.1:${srv.address().port}/escenas.html?muestras=${muestras}&escenas=${encodeURIComponent(escenas)}`], { stdio: 'ignore' });
nav.on('exit', () => fin('el navegador se cerró antes de terminar'));
const r = await terminado;
nav.kill(); await Promise.all(comprimiendo); if (fotos) await cierra(fotos);
srv.close(); srv.closeAllConnections();
await new Promise((ok) => setTimeout(ok, 800));
try { rmSync(perfil, { recursive: true, force: true, maxRetries: 5 }); } catch { /* el sistema lo limpia */ }
if (r !== 'ok') { console.error(r); process.exit(1); }
