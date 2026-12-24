// Lo común de los generadores: un servidor local, un Chrome sin ventana que
// dibuja con la tarjeta gráfica, y ffmpeg.
import { createServer } from 'node:http';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, extname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

export const aqui = dirname(fileURLToPath(import.meta.url));
export const activos = join(aqui, '../../app/assets');
export const arg = (n, d) => { const i = process.argv.indexOf(`--${n}`); return i < 0 ? d : process.argv[i + 1]; };
export const ffmpeg = (w, h, fps, salida) => spawn('ffmpeg', ['-loglevel', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba',
  '-s', `${w}x${h}`, '-r', `${fps}`, '-i', '-', ...salida], { stdio: ['pipe', 'inherit', 'inherit'] });
export const cierra = async (p) => { p.stdin.end(); const [c] = await once(p, 'close'); if (c) throw Error(`ffmpeg terminó con ${c}`); };

/** Abre `pagina` y entrega a `recibe(parametros, datos)` cada imagen que envía. */
export async function dibuja(pagina, query, recibe) {
  const chrome = [process.env.CHROME, 'C:/Program Files/Google/Chrome/Application/chrome.exe',
    'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', '/usr/bin/google-chrome'].find((r) => r && existsSync(r));
  if (!chrome) throw Error('No encuentro Chrome ni Edge; indica la ruta en CHROME');
  const tipos = { '.html': 'text/html', '.js': 'text/javascript', '.glsl': 'text/plain', '.ttf': 'font/ttf' };
  let fin; const terminado = new Promise((r) => { fin = r; });
  const srv = createServer(async (req, res) => {
    try {
      const url = new URL(req.url, 'http://x');
      if (req.method === 'GET') {
        const n = url.pathname.replace(/[^\w.-]/g, ''), f = join(extname(n) === '.ttf' ? join(activos, 'fonts') : aqui, n);
        if (!tipos[extname(f)] || !existsSync(f)) return res.writeHead(404).end();
        return res.writeHead(200, { 'content-type': tipos[extname(f)] }).end(readFileSync(f));
      }
      const trozos = []; for await (const t of req) trozos.push(t);
      const datos = Buffer.concat(trozos);
      if (url.pathname === '/fin') { res.end(); return fin(datos.toString()); }
      await recibe(Object.fromEntries(url.searchParams), datos);
      res.end();
    } catch (err) { res.writeHead(500).end(); fin(String(err.stack || err)); }
  }).listen(0, '127.0.0.1');
  await once(srv, 'listening');
  const perfil = mkdtempSync(join(tmpdir(), 'taller3d-'));
  const nav = spawn(chrome, ['--headless=new', `--user-data-dir=${perfil}`, '--no-first-run', '--no-default-browser-check', '--disable-gpu-watchdog',
    '--ignore-gpu-blocklist', `http://127.0.0.1:${srv.address().port}/${pagina}?${new URLSearchParams(query)}`], { stdio: 'ignore' });
  nav.on('exit', () => fin('el navegador se cerró antes de terminar'));
  const r = await terminado;
  nav.kill(); srv.close(); srv.closeAllConnections();
  await new Promise((ok) => setTimeout(ok, 800));
  try { rmSync(perfil, { recursive: true, force: true, maxRetries: 5 }); } catch { /* el sistema lo limpia */ }
  return r;
}
