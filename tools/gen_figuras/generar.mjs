// Genera las figuras de nivel (5 capas SVG por nivel) y deja listos los datos:
//   - app/assets/figuras/<id>/{cuerpo,brazo_izq,brazo_der,cabeza,ojos}.svg
//   - campo `figura` en app/assets/books/silabilandia/niveles.json
//   - saludos en tools/gen_voz/textos_fijos.json
//   - carpetas en app/pubspec.yaml
// Uso: node generar.mjs   (idempotente; no toca v, m, p: son del piloto, dibujadas a mano)
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const raiz = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const app = join(raiz, 'app');
const INK = '#4a3426';
const W = (inner) => `<svg viewBox="0 0 100 100" xmlns="http://www.w3.org/2000/svg"><g stroke="${INK}" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round">${inner}</g></svg>\n`;
const N = (inner) => `<svg viewBox="0 0 100 100" xmlns="http://www.w3.org/2000/svg">${inner}</svg>\n`;
const eyes = (y = 36, dx = 9, r = 3.4) =>
  N(`<circle cx="${50 - dx}" cy="${y}" r="${r}" fill="#2b1d14"/><circle cx="${50 + dx}" cy="${y}" r="${r}" fill="#2b1d14"/><circle cx="${51.2 - dx}" cy="${y - 1.2}" r="1.1" fill="#fff"/><circle cx="${51.2 + dx}" cy="${y - 1.2}" r="1.1" fill="#fff"/>`);
const arms = (f, x1 = 27, x2 = 73) => ({
  brazo_izq: W(`<ellipse cx="${x1}" cy="73" rx="7" ry="15" fill="${f}"/>`),
  brazo_der: W(`<ellipse cx="${x2}" cy="73" rx="7" ry="15" fill="${f}"/>`),
});
const torso = (f, b, extra = '') => W(`${extra}<ellipse cx="50" cy="72" rx="23" ry="24" fill="${f}"/><ellipse cx="50" cy="77" rx="14" ry="15" fill="${b}" stroke="none"/><ellipse cx="38" cy="95" rx="9" ry="5" fill="${f}"/><ellipse cx="62" cy="95" rx="9" ry="5" fill="${f}"/>`);
const EARS = {
  round: (f, i) => `<circle cx="28" cy="22" r="9" fill="${f}"/><circle cx="72" cy="22" r="9" fill="${f}"/><circle cx="28" cy="22" r="4.5" fill="${i}" stroke="none"/><circle cx="72" cy="22" r="4.5" fill="${i}" stroke="none"/>`,
  big: (f, i) => `<circle cx="22" cy="34" r="12" fill="${f}"/><circle cx="78" cy="34" r="12" fill="${f}"/><circle cx="22" cy="34" r="6.5" fill="${i}" stroke="none"/><circle cx="78" cy="34" r="6.5" fill="${i}" stroke="none"/>`,
  point: (f, i) => `<polygon points="27,34 26,8 44,22" fill="${f}"/><polygon points="73,34 74,8 56,22" fill="${f}"/><polygon points="30,28 30,15 39,22" fill="${i}" stroke="none"/><polygon points="70,28 70,15 61,22" fill="${i}" stroke="none"/>`,
  long: (f, i) => `<ellipse cx="34" cy="12" rx="6" ry="14" fill="${f}"/><ellipse cx="66" cy="12" rx="6" ry="14" fill="${f}"/><ellipse cx="34" cy="13" rx="2.5" ry="9" fill="${i}" stroke="none"/><ellipse cx="66" cy="13" rx="2.5" ry="9" fill="${i}" stroke="none"/>`,
  side: (f) => `<ellipse cx="25" cy="30" rx="8" ry="13" fill="${f}" transform="rotate(25 25 30)"/><ellipse cx="75" cy="30" rx="8" ry="13" fill="${f}" transform="rotate(-25 75 30)"/>`,
  small: (f, i) => `<circle cx="31" cy="24" r="6" fill="${f}"/><circle cx="69" cy="24" r="6" fill="${f}"/><circle cx="31" cy="24" r="2.6" fill="${i}" stroke="none"/><circle cx="69" cy="24" r="2.6" fill="${i}" stroke="none"/>`,
  none: () => '',
};
const MOUTH = '<path d="M44 53 Q50 58 56 53" fill="none" stroke-width="2.5"/>';
// Animal genérico: pelaje, panza, orejas, hocico, adornos de cabeza y de cuerpo.
const animal = ({ f, b, ears = 'round', ei, hocico = '#fff3e0', nose = '#2b1d14', hx = '', bx = '', tail = '', long = false, mouth = MOUTH }) => ({
  cuerpo: torso(f, b, tail + bx),
  cabeza: W(`${EARS[ears](f, ei || b)}<circle cx="50" cy="40" r="22" fill="${f}"/>${hx}<ellipse cx="50" cy="${long ? 51 : 48}" rx="${long ? 12 : 11}" ry="${long ? 11 : 8}" fill="${hocico}"/><ellipse cx="50" cy="${long ? 48 : 44}" rx="4.5" ry="3" fill="${nose}"/>${mouth}`),
  ojos: eyes(),
  ...arms(f),
});
const stripes = (c, n = 4) => Array.from({ length: n }, (_, i) => `<path d="M${30 + i * 14} 56 q3 8 0 16" fill="none" stroke="${c}" stroke-width="4"/>`).join('');
const spots = (c, pts) => pts.map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" stroke="none"/>`).join('');
const star = (cx, cy, R, r, n = 5) => Array.from({ length: n * 2 }, (_, i) => { const a = -Math.PI / 2 + (i * Math.PI) / n; const q = i % 2 ? r : R; return `${(cx + q * Math.cos(a)).toFixed(1)},${(cy + q * Math.sin(a)).toFixed(1)}`; }).join(' ');
const NOSE_PINK = '#e58a8a';
const OBJ_ARMS = (f) => arms(f, 22, 78);

const F = {};
// ---------- Mundo 1 ----------
F.s = { nombre: 'Sapo', art: 'el',
  cuerpo: torso('#6cbf4a', '#e6f2b0'),
  cabeza: W(`<circle cx="36" cy="24" r="10" fill="#6cbf4a"/><circle cx="64" cy="24" r="10" fill="#6cbf4a"/><ellipse cx="50" cy="42" rx="26" ry="19" fill="#6cbf4a"/><path d="M32 48 Q50 62 68 48" fill="none" stroke-width="3"/><circle cx="45" cy="40" r="1.4" fill="${INK}" stroke="none"/><circle cx="55" cy="40" r="1.4" fill="${INK}" stroke="none"/>`),
  ojos: eyes(24, 14, 4.2), ...arms('#6cbf4a') };
F.l = { nombre: 'León', art: 'el', ...animal({ f: '#e0a43a', b: '#f5dca0', ears: 'small', hocico: '#f5dca0', nose: NOSE_PINK,
  tail: `<path d="M70 86 Q92 84 88 62" fill="none" stroke-width="4"/><circle cx="88" cy="60" r="6" fill="#a8641f"/>` }) };
F.l.cabeza = W(`<circle cx="50" cy="40" r="30" fill="#a8641f"/>${EARS.small('#e0a43a', '#f5dca0')}<circle cx="50" cy="40" r="20" fill="#e0a43a"/><ellipse cx="50" cy="47" rx="11" ry="8" fill="#f5dca0"/><polygon points="45,42 55,42 50,48" fill="${NOSE_PINK}"/>${MOUTH}`);
F.n = { nombre: 'Nube', art: 'la',
  cuerpo: W(`<path d="M24 88 Q8 88 10 72 Q12 58 28 60 Q28 40 48 42 Q60 28 74 42 Q92 42 90 62 Q96 78 82 88 Z" fill="#fff" stroke="#6aa6d9"/>`),
  cabeza: W(`<circle cx="36" cy="68" r="5" fill="#ffb3c1" stroke="none"/><circle cx="64" cy="68" r="5" fill="#ffb3c1" stroke="none"/><path d="M44 70 Q50 76 56 70" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(60, 11), ...arms('#e8f2fb', 20, 80) };
F.t = { nombre: 'Tortuga', art: 'la',
  cuerpo: W(`<ellipse cx="38" cy="95" rx="9" ry="5" fill="#9bd16c"/><ellipse cx="62" cy="95" rx="9" ry="5" fill="#9bd16c"/><path d="M20 86 Q20 52 50 52 Q80 52 80 86 Z" fill="#4f9d5d"/><path d="M50 52 V86 M32 62 L40 86 M68 62 L60 86 M24 76 H76" fill="none" stroke-width="2.5"/>`),
  cabeza: W(`<circle cx="50" cy="38" r="19" fill="#9bd16c"/><path d="M42 47 Q50 53 58 47" fill="none" stroke-width="2.5"/><circle cx="35" cy="45" r="3.5" fill="#ffb3c1" stroke="none"/><circle cx="65" cy="45" r="3.5" fill="#ffb3c1" stroke="none"/>`),
  ojos: eyes(34), ...arms('#9bd16c', 24, 76) };
F.d = { nombre: 'Delfín', art: 'el',
  cuerpo: torso('#5aa9e6', '#e8f4fb', `<path d="M70 84 Q90 86 92 70 Q84 76 74 74 Z" fill="#5aa9e6"/><path d="M44 50 Q50 38 58 50 Z" fill="#5aa9e6"/>`),
  cabeza: W(`<ellipse cx="50" cy="40" rx="23" ry="21" fill="#5aa9e6"/><ellipse cx="50" cy="53" rx="13" ry="7" fill="#8cc4ee"/><path d="M42 54 Q50 59 58 54" fill="none" stroke-width="2.5"/><path d="M46 17 Q50 6 54 17" fill="none"/>`),
  ojos: eyes(37, 10), ...arms('#5aa9e6') };
F.r = { nombre: 'Ratón', art: 'el', ...animal({ f: '#b8b8c4', b: '#f3e6e6', ears: 'big', ei: '#ffb3c1', hocico: '#f3e6e6', nose: NOSE_PINK,
  tail: `<path d="M70 88 Q96 90 90 66" fill="none" stroke="#e58a8a" stroke-width="3"/>`,
  hx: `<path d="M30 50 H18 M30 54 L19 60 M70 50 H82 M70 54 L81 60" fill="none" stroke-width="1.8"/>` }) };
F.c = { nombre: 'Caballo', art: 'el', ...animal({ f: '#9c6b3f', b: '#c99b6b', ears: 'point', ei: '#c99b6b', hocico: '#c99b6b', long: true,
  tail: `<path d="M70 82 Q96 90 88 100 Q76 94 70 92 Z" fill="#4a3426"/>`,
  hx: `<path d="M44 20 Q38 30 40 44 L34 44 Q30 28 40 16 Z" fill="#4a3426"/>` }) };
F['ñ'] = { nombre: 'Ñu', art: 'el', ...animal({ f: '#7a7f8a', b: '#a4a9b3', ears: 'side', hocico: '#a4a9b3', long: true, nose: '#2b1d14',
  hx: `<path d="M30 24 Q16 12 22 2 M70 24 Q84 12 78 2" fill="none" stroke="#e8dcc0" stroke-width="5"/><path d="M44 62 Q50 76 56 62 Z" fill="#4a3426"/>` }) };
F.vv = { nombre: 'Vaca', art: 'la', ...animal({ f: '#fff', b: '#fff', ears: 'side', hocico: '#ffb3c1', nose: '#e58a8a', bx: spots('#2b1d14', [[36, 62, 6], [64, 80, 7]]),
  hx: `<path d="M32 22 L28 10 M68 22 L72 10" fill="none" stroke="#e8dcc0" stroke-width="5"/>${spots('#2b1d14', [[40, 28, 6]])}` }) };
F.b = { nombre: 'Ballena', art: 'la',
  cuerpo: W(`<path d="M72 78 Q92 84 94 64 Q82 70 74 68 Z" fill="#4a8fd6"/><ellipse cx="50" cy="72" rx="30" ry="24" fill="#4a8fd6"/><ellipse cx="50" cy="82" rx="22" ry="12" fill="#e8f4fb" stroke="none"/><ellipse cx="38" cy="95" rx="9" ry="5" fill="#4a8fd6"/><ellipse cx="62" cy="95" rx="9" ry="5" fill="#4a8fd6"/>`),
  cabeza: W(`<ellipse cx="50" cy="40" rx="26" ry="21" fill="#4a8fd6"/><path d="M50 20 V10 M44 12 L50 6 L56 12" fill="none" stroke="#6ec6ff"/><path d="M40 52 Q50 60 60 52" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(38, 12), ...arms('#4a8fd6', 22, 78) };
F.g = { nombre: 'Gato', art: 'el', ...animal({ f: '#f0a040', b: '#fff0d0', ears: 'point', ei: '#ffb3c1', hocico: '#fff0d0', nose: NOSE_PINK,
  tail: `<path d="M70 88 Q96 86 88 56" fill="none" stroke="#f0a040" stroke-width="7"/>`,
  hx: `<path d="M46 20 V28 M54 20 V28 M50 18 V26" fill="none" stroke-width="2.5" stroke="#c97a20"/><path d="M30 50 H17 M30 54 L18 60 M70 50 H83 M70 54 L82 60" fill="none" stroke-width="1.8"/>` }) };
F.y = { nombre: 'Yegua', art: 'la', ...animal({ f: '#c9885a', b: '#e8c08a', ears: 'point', ei: '#e8c08a', hocico: '#e8c08a', long: true,
  tail: `<path d="M70 82 Q96 90 88 100 Q76 94 70 92 Z" fill="#e8c08a"/>`,
  hx: `<path d="M44 20 Q38 30 40 44 L34 44 Q30 28 40 16 Z" fill="#e8c08a"/><path d="M60 26 l8 -6 M62 31 l9 -2" fill="none" stroke="#2b1d14" stroke-width="2"/>` }) };
F.f = { nombre: 'Foca', art: 'la', ...animal({ f: '#8fa3b3', b: '#dfe8ee', ears: 'none', hocico: '#dfe8ee', nose: '#2b1d14',
  hx: `<path d="M30 50 H16 M30 54 L17 60 M70 50 H84 M70 54 L83 60" fill="none" stroke-width="1.8"/>` }) };
F.h = { nombre: 'Hormiga', art: 'la',
  cuerpo: W(`<ellipse cx="50" cy="82" rx="19" ry="17" fill="#a04030"/><ellipse cx="50" cy="63" rx="12" ry="9" fill="#a04030"/><path d="M38 90 L30 100 M62 90 L70 100 M40 70 L28 78 M60 70 L72 78" fill="none" stroke-width="3"/>`),
  cabeza: W(`<path d="M40 22 Q34 6 22 8 M60 22 Q66 6 78 8" fill="none" stroke-width="3"/><circle cx="50" cy="38" r="20" fill="#a04030"/><path d="M42 48 Q50 54 58 48" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(36, 9), ...arms('#a04030') };
F.z = { nombre: 'Zorro', art: 'el', ...animal({ f: '#e8742a', b: '#fff', ears: 'point', ei: '#2b1d14', hocico: '#fff',
  tail: `<path d="M68 86 Q98 90 92 58 Q80 70 68 74 Z" fill="#e8742a"/><path d="M92 58 Q96 70 86 76 Q90 68 92 58 Z" fill="#fff" stroke="none"/>` }) };
F.ll = { nombre: 'Llama', art: 'la', ...animal({ f: '#f0e0c0', b: '#fff8e8', ears: 'long', ei: '#ffb3c1', hocico: '#fff8e8', nose: NOSE_PINK,
  hx: `<path d="M38 20 Q44 12 50 18 Q56 10 62 20" fill="#fff8e8"/>`, bx: `<path d="M30 60 Q50 52 70 60" fill="none" stroke="#e8d4a8" stroke-width="3"/>` }) };
F.gu = { nombre: 'Guepardo', art: 'el', ...animal({ f: '#e8b84a', b: '#fff0c0', ears: 'round', ei: '#fff0c0', hocico: '#fff0c0', nose: '#2b1d14',
  bx: spots('#2b1d14', [[38, 62, 2.2], [60, 66, 2.2], [46, 82, 2.2], [64, 84, 2.2]]),
  hx: spots('#2b1d14', [[38, 24, 1.8], [60, 22, 1.8], [50, 18, 1.8]]) + `<path d="M40 40 Q40 50 44 54 M60 40 Q60 50 56 54" fill="none" stroke-width="2"/>`,
  tail: `<path d="M70 88 Q96 88 90 62" fill="none" stroke="#e8b84a" stroke-width="7"/>` }) };
F.ce = { nombre: 'Cebra', art: 'la', ...animal({ f: '#fff', b: '#fff', ears: 'round', ei: '#2b1d14', hocico: '#6a6a74', nose: '#2b1d14', long: true,
  bx: stripes('#2b1d14'), hx: `<path d="M50 18 V28 M40 20 L42 28 M60 20 L58 28 M30 34 L38 38 M70 34 L62 38" fill="none" stroke="#2b1d14" stroke-width="3"/>` }) };
F.ch = { nombre: 'Chivo', art: 'el', ...animal({ f: '#d8d0c0', b: '#f0e8d8', ears: 'side', hocico: '#f0e8d8', nose: '#4a3426',
  hx: `<path d="M34 24 Q24 14 30 4 M66 24 Q76 14 70 4" fill="none" stroke="#a09070" stroke-width="5"/><path d="M45 60 Q50 74 55 60 Z" fill="#f0e8d8"/>` }) };
F.qu = { nombre: 'Quetzal', art: 'el',
  cuerpo: W(`<path d="M62 86 Q70 100 56 100 M66 86 Q80 100 70 100" fill="none" stroke="#1f8a54" stroke-width="5"/><ellipse cx="50" cy="72" rx="22" ry="24" fill="#2fae6b"/><ellipse cx="50" cy="78" rx="14" ry="15" fill="#e03a3a" stroke="none"/><ellipse cx="40" cy="95" rx="8" ry="3.5" fill="#f2a03a"/><ellipse cx="60" cy="95" rx="8" ry="3.5" fill="#f2a03a"/>`),
  cabeza: W(`<path d="M44 18 Q50 6 56 18" fill="#e03a3a"/><circle cx="50" cy="38" r="20" fill="#2fae6b"/><polygon points="44,44 56,44 50,56" fill="#ffd23f"/>`),
  ojos: eyes(34), ...arms('#2fae6b') };
F.ge = { nombre: 'Girasol', art: 'el',
  cuerpo: W(`<path d="M50 60 V100" stroke="#3f9d46" stroke-width="6" fill="none"/><ellipse cx="34" cy="82" rx="12" ry="6" fill="#5fbf5f" transform="rotate(-25 34 82)"/><ellipse cx="66" cy="88" rx="12" ry="6" fill="#5fbf5f" transform="rotate(25 66 88)"/>`),
  cabeza: W(`${Array.from({ length: 12 }, (_, i) => `<ellipse cx="50" cy="12" rx="6" ry="12" fill="#ffd23f" transform="rotate(${i * 30} 50 40)"/>`).join('')}<circle cx="50" cy="40" r="19" fill="#8b5a2b"/><path d="M42 48 Q50 55 58 48" fill="none" stroke="#fff" stroke-width="2.5"/>`),
  ojos: eyes(36, 8), ...arms('#3f9d46', 30, 70) };
// ---------- Mundo 2 ----------
F.es = { nombre: 'Estrella', art: 'la',
  cuerpo: W(`<polygon points="${star(50, 55, 44, 19)}" fill="#ffd23f"/>`),
  cabeza: W(`<circle cx="38" cy="62" r="4.5" fill="#ffb3c1" stroke="none"/><circle cx="62" cy="62" r="4.5" fill="#ffb3c1" stroke="none"/><path d="M44 62 Q50 69 56 62" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(54, 8), brazo_izq: W(`<ellipse cx="22" cy="76" rx="6" ry="9" fill="#ffd23f"/>`), brazo_der: W(`<ellipse cx="78" cy="76" rx="6" ry="9" fill="#ffd23f"/>`) };
F.an = { nombre: 'Ancla', art: 'el',
  cuerpo: W(`<path d="M50 24 V84 M30 40 H70" fill="none" stroke="#3b5b8c" stroke-width="7"/><path d="M16 66 Q20 92 50 92 Q80 92 84 66" fill="none" stroke="#3b5b8c" stroke-width="7"/>`),
  cabeza: W(`<circle cx="50" cy="16" r="8" fill="none" stroke="#3b5b8c" stroke-width="5"/><circle cx="50" cy="60" r="14" fill="#6a8fc4"/><path d="M45 64 Q50 69 55 64" fill="none" stroke-width="2"/>`),
  ojos: eyes(57, 6, 2.6), ...OBJ_ARMS('#3b5b8c') };
F.ar = { nombre: 'Ardilla', art: 'la', ...animal({ f: '#b5652a', b: '#f0d3a8', ears: 'point', ei: '#f0d3a8', hocico: '#f0d3a8', nose: '#2b1d14',
  tail: `<path d="M68 90 Q100 96 96 54 Q94 40 80 50 Q86 70 68 76 Z" fill="#b5652a"/>` }) };
F.al = { nombre: 'Alce', art: 'el', ...animal({ f: '#7a5230', b: '#a07848', ears: 'side', hocico: '#a07848', long: true, nose: '#2b1d14',
  hx: `<path d="M32 22 Q16 20 14 6 M24 14 L14 18 M68 22 Q84 20 86 6 M76 14 L86 18" fill="none" stroke="#e8dcc0" stroke-width="5"/>` }) };
F.ez = { nombre: 'Avestruz', art: 'el',
  cuerpo: W(`<ellipse cx="50" cy="74" rx="24" ry="20" fill="#2b2b33"/><path d="M62 88 Q78 80 74 66" fill="none" stroke="#fff" stroke-width="6"/><path d="M42 92 V102 M58 92 V102" fill="none" stroke="#e8a090" stroke-width="5"/>`),
  cabeza: W(`<rect x="45" y="36" width="10" height="26" fill="#e8a090"/><circle cx="50" cy="28" r="13" fill="#e8a090"/><polygon points="43,32 30,36 43,38" fill="#f2a03a"/><path d="M46 14 Q50 4 54 14" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(26, 5, 2.6), ...arms('#2b2b33', 28, 72) };
F.em = { nombre: 'Embudo', art: 'el',
  cuerpo: W(`<rect x="44" y="70" width="12" height="26" fill="#9aa7b5"/><polygon points="12,22 88,22 56,70 44,70" fill="#b8c4d0"/>`),
  cabeza: W(`<rect x="8" y="18" width="84" height="8" rx="4" fill="#9aa7b5"/><circle cx="34" cy="48" r="4" fill="#ffb3c1" stroke="none"/><circle cx="66" cy="48" r="4" fill="#ffb3c1" stroke="none"/><path d="M45 50 Q50 56 55 50" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(40, 9, 3), ...OBJ_ARMS('#9aa7b5') };
F.ey = { nombre: 'Rey', art: 'el',
  cuerpo: torso('#7b4fb8', '#e8d4ff', `<path d="M28 60 L22 98 L40 98 Z M72 60 L78 98 L60 98 Z" fill="#c0392b" stroke="none"/>`),
  cabeza: W(`<circle cx="50" cy="42" r="21" fill="#f2c9a0"/><path d="M36 56 Q50 80 64 56 Q50 64 36 56 Z" fill="#e8e8e8"/><polygon points="30,26 30,6 40,16 50,2 60,16 70,6 70,26" fill="#ffd23f"/>`),
  ojos: eyes(40, 8, 3), ...arms('#7b4fb8') };
F.xi = { nombre: 'Taxi', art: 'el',
  cuerpo: W(`<rect x="12" y="52" width="76" height="34" rx="9" fill="#ffd23f"/><rect x="26" y="36" width="48" height="24" rx="8" fill="#ffd23f"/><circle cx="30" cy="90" r="9" fill="#2b2b33"/><circle cx="70" cy="90" r="9" fill="#2b2b33"/><circle cx="30" cy="90" r="3.5" fill="#ccc" stroke="none"/><circle cx="70" cy="90" r="3.5" fill="#ccc" stroke="none"/><path d="M12 68 H88" fill="none" stroke="#2b2b33" stroke-width="3"/>`),
  cabeza: W(`<rect x="42" y="26" width="16" height="9" rx="2" fill="#fff"/><rect x="31" y="41" width="38" height="14" rx="5" fill="#bfe3ff"/><path d="M44 74 Q50 80 56 74" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(48, 9, 2.8), ...OBJ_ARMS('#ffd23f') };
F.oc = { nombre: 'Doctora', art: 'la',
  cuerpo: torso('#fff', '#e8f4fb', `<path d="M42 56 Q38 74 50 78 Q62 74 58 56" fill="none" stroke="#3a86ff" stroke-width="3"/>`),
  cabeza: W(`<circle cx="50" cy="12" r="9" fill="#6b3f1f"/><circle cx="50" cy="40" r="21" fill="#f2c9a0"/><path d="M29 38 Q50 4 71 38 Q60 22 29 38 Z" fill="#6b3f1f"/><circle cx="50" cy="26" r="6" fill="#fff"/><path d="M44 50 Q50 56 56 50" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(40, 8, 3), ...arms('#fff') };
// ---------- Mundo 3 ----------
F.pl = { nombre: 'Planeta', art: 'el',
  cuerpo: W(`<circle cx="50" cy="55" r="34" fill="#c85a2a"/><path d="M26 40 Q50 32 74 44" fill="none" stroke="#e8946a" stroke-width="5"/>`),
  cabeza: W(`<ellipse cx="50" cy="60" rx="48" ry="10" fill="none" stroke="#ffd9a0" stroke-width="6"/><path d="M44 68 Q50 74 56 68" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(54, 10), brazo_izq: W(`<ellipse cx="14" cy="80" rx="5" ry="8" fill="#c85a2a"/>`), brazo_der: W(`<ellipse cx="86" cy="80" rx="5" ry="8" fill="#c85a2a"/>`) };
F.cl = { nombre: 'Clarinete', art: 'el',
  cuerpo: W(`<rect x="40" y="16" width="20" height="62" rx="4" fill="#2b2b33"/><path d="M36 78 H64 L70 96 H30 Z" fill="#2b2b33"/><circle cx="50" cy="70" r="3" fill="#cfd4dc" stroke="none"/><circle cx="50" cy="26" r="3" fill="#cfd4dc" stroke="none"/>`),
  cabeza: W(`<path d="M45 56 Q50 61 55 56" fill="none" stroke="#fff" stroke-width="2.5"/>`),
  ojos: N(`<circle cx="45" cy="44" r="3.4" fill="#fff"/><circle cx="55" cy="44" r="3.4" fill="#fff"/><circle cx="45.5" cy="44.5" r="1.5" fill="#2b1d14"/><circle cx="55.5" cy="44.5" r="1.5" fill="#2b1d14"/>`),
  ...arms('#2b2b33', 34, 66) };
F.bl = { nombre: 'Bloques', art: 'los',
  cuerpo: W(`<rect x="28" y="72" width="44" height="26" rx="3" fill="#3a86ff"/><rect x="28" y="46" width="44" height="26" rx="3" fill="#e8505b"/><rect x="28" y="20" width="44" height="26" rx="3" fill="#ffd23f"/>`),
  cabeza: W(`<path d="M44 62 Q50 68 56 62" fill="none" stroke="#fff" stroke-width="2.5"/>`),
  ojos: eyes(54, 8, 3), ...arms('#e8505b', 20, 80) };
F.gl = { nombre: 'Globo', art: 'el',
  cuerpo: W(`<path d="M50 74 Q46 86 54 94 Q48 100 50 100" fill="none" stroke-width="2.5"/><polygon points="46,70 54,70 50,76" fill="#e8505b"/>`),
  cabeza: W(`<path d="M50 8 Q82 8 82 42 Q82 66 50 72 Q18 66 18 42 Q18 8 50 8 Z" fill="#e8505b"/><path d="M32 22 Q36 16 44 14" fill="none" stroke="#fff" stroke-width="3" opacity=".6"/><path d="M42 50 Q50 58 58 50" fill="none" stroke="#fff" stroke-width="2.5"/>`),
  ojos: eyes(38, 10), brazo_izq: W(`<ellipse cx="18" cy="60" rx="5" ry="9" fill="#e8505b"/>`), brazo_der: W(`<ellipse cx="82" cy="60" rx="5" ry="9" fill="#e8505b"/>`) };
F.fl = { nombre: 'Flamenco', art: 'el',
  cuerpo: W(`<path d="M42 90 V102 M58 90 V102" fill="none" stroke="#f56fa1" stroke-width="4"/><ellipse cx="50" cy="72" rx="23" ry="19" fill="#f56fa1"/><ellipse cx="50" cy="78" rx="13" ry="10" fill="#ffb3cf" stroke="none"/>`),
  cabeza: W(`<circle cx="50" cy="36" r="18" fill="#f56fa1"/><path d="M42 40 Q42 54 58 52 L56 46 Q50 48 50 40 Z" fill="#2b2b33"/>`),
  ojos: eyes(32, 9, 3), ...arms('#f56fa1') };
F.pr = { nombre: 'Princesa', art: 'la',
  cuerpo: W(`<path d="M36 58 L12 98 H88 L64 58 Z" fill="#ff8fc0"/><path d="M36 58 H64 V68 H36 Z" fill="#ffb3d9"/>`),
  cabeza: W(`<path d="M24 36 Q20 76 30 82 L34 44 Z M76 36 Q80 76 70 82 L66 44 Z" fill="#e8a838"/><circle cx="50" cy="40" r="21" fill="#f2c9a0"/><path d="M29 36 Q50 6 71 36 Q58 22 29 36 Z" fill="#e8a838"/><polygon points="38,20 40,8 45,16 50,6 55,16 60,8 62,20" fill="#ffd23f"/><path d="M44 50 Q50 56 56 50" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(40, 8, 3), ...arms('#f2c9a0') };
F.tr = { nombre: 'Tren', art: 'el',
  cuerpo: W(`<rect x="10" y="44" width="52" height="38" rx="8" fill="#2a7fd4"/><rect x="58" y="28" width="30" height="54" rx="5" fill="#e8505b"/><rect x="8" y="76" width="84" height="8" fill="#4a4a55"/><circle cx="26" cy="90" r="8" fill="#2b2b33"/><circle cx="50" cy="90" r="8" fill="#2b2b33"/><circle cx="78" cy="90" r="8" fill="#2b2b33"/><rect x="20" y="28" width="12" height="18" fill="#4a4a55"/>`),
  cabeza: W(`<circle cx="26" cy="16" r="7" fill="#e8e8e8" stroke="none"/><circle cx="36" cy="8" r="5" fill="#e8e8e8" stroke="none"/><rect x="64" y="34" width="18" height="14" rx="3" fill="#bfe3ff"/><path d="M28 64 Q34 70 40 64" fill="none" stroke="#fff" stroke-width="2.5"/>`),
  ojos: N(`<circle cx="26" cy="58" r="3.4" fill="#fff"/><circle cx="42" cy="58" r="3.4" fill="#fff"/><circle cx="26.5" cy="58.5" r="1.6" fill="#2b1d14"/><circle cx="42.5" cy="58.5" r="1.6" fill="#2b1d14"/>`),
  brazo_izq: W(`<ellipse cx="16" cy="66" rx="5" ry="8" fill="#2a7fd4"/>`), brazo_der: W(`<ellipse cx="84" cy="62" rx="5" ry="8" fill="#e8505b"/>`) };
F.gr = { nombre: 'Grillo', art: 'el',
  cuerpo: W(`<path d="M30 80 L18 98 M70 80 L82 98" fill="none" stroke="#5a8f2a" stroke-width="5"/><ellipse cx="50" cy="74" rx="22" ry="22" fill="#7cb342"/><ellipse cx="50" cy="80" rx="13" ry="13" fill="#c5e08a" stroke="none"/><ellipse cx="38" cy="95" rx="9" ry="4" fill="#5a8f2a"/><ellipse cx="62" cy="95" rx="9" ry="4" fill="#5a8f2a"/>`),
  cabeza: W(`<path d="M40 20 Q30 4 14 4 M60 20 Q70 4 86 4" fill="none" stroke-width="2.5"/><circle cx="50" cy="38" r="20" fill="#7cb342"/><path d="M42 48 Q50 54 58 48" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(34, 9, 4.4), ...arms('#7cb342') };
F.dr = { nombre: 'Dragón', art: 'el',
  cuerpo: W(`<path d="M18 62 Q4 54 8 40 Q22 44 30 58 Z M82 62 Q96 54 92 40 Q78 44 70 58 Z" fill="#7ad48a"/><path d="M70 86 Q96 88 94 70 Q86 76 74 74 Z" fill="#43a55b"/><ellipse cx="50" cy="72" rx="23" ry="24" fill="#43a55b"/><ellipse cx="50" cy="77" rx="14" ry="15" fill="#ffe08a" stroke="none"/><ellipse cx="38" cy="95" rx="9" ry="5" fill="#43a55b"/><ellipse cx="62" cy="95" rx="9" ry="5" fill="#43a55b"/>`),
  cabeza: W(`<polygon points="34,24 30,6 44,18" fill="#e8dcc0"/><polygon points="66,24 70,6 56,18" fill="#e8dcc0"/><circle cx="50" cy="40" r="22" fill="#43a55b"/><ellipse cx="50" cy="49" rx="12" ry="8" fill="#7ad48a"/><circle cx="46" cy="48" r="1.6" fill="#2b1d14" stroke="none"/><circle cx="54" cy="48" r="1.6" fill="#2b1d14" stroke="none"/><path d="M44 54 Q50 58 56 54" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(34), ...arms('#43a55b') };
F.cr = { nombre: 'Crayón', art: 'el',
  cuerpo: W(`<rect x="30" y="34" width="40" height="62" rx="3" fill="#3a86ff"/><rect x="30" y="56" width="40" height="22" fill="#fff"/>`),
  cabeza: W(`<polygon points="30,34 70,34 50,6" fill="#e8b878"/><polygon points="43,16 57,16 50,6" fill="#3a86ff"/><path d="M44 66 Q50 72 56 66" fill="none" stroke-width="2.5"/>`),
  ojos: eyes(46, 8, 3), ...arms('#3a86ff', 24, 76) };
F.br = { nombre: 'Brócoli', art: 'el',
  cuerpo: W(`<path d="M38 52 H62 L66 96 H34 Z" fill="#a8d878"/><ellipse cx="38" cy="95" rx="9" ry="4" fill="#a8d878"/><ellipse cx="62" cy="95" rx="9" ry="4" fill="#a8d878"/>`),
  cabeza: W(`<circle cx="26" cy="38" r="15" fill="#3f9d46"/><circle cx="74" cy="38" r="15" fill="#3f9d46"/><circle cx="38" cy="22" r="17" fill="#3f9d46"/><circle cx="62" cy="22" r="17" fill="#3f9d46"/><circle cx="50" cy="40" r="19" fill="#3f9d46"/><path d="M44 50 Q50 56 56 50" fill="none" stroke="#fff" stroke-width="2.5"/>`),
  ojos: eyes(40, 9, 3.2), ...arms('#a8d878', 30, 70) };
F.fr = { nombre: 'Fresa', art: 'la',
  cuerpo: W(`<path d="M50 96 Q16 80 18 54 Q22 38 50 38 Q78 38 82 54 Q84 80 50 96 Z" fill="#e53950"/>${spots('#ffe08a', [[34, 62, 1.8], [60, 56, 1.8], [46, 78, 1.8], [68, 72, 1.8], [30, 74, 1.8]])}`),
  cabeza: W(`<path d="M50 40 L36 30 L44 26 L50 14 L56 26 L64 30 Z" fill="#3f9d46"/><path d="M44 66 Q50 72 56 66" fill="none" stroke="#fff" stroke-width="2.5"/>`),
  ojos: eyes(55, 9, 3.2), ...arms('#e53950', 20, 80) };

// ---------- salida ----------
const rutaNiveles = join(app, 'assets', 'books', 'silabilandia', 'niveles.json');
const crudo = readFileSync(rutaNiveles, 'utf8');
const crlf = crudo.includes('\r\n');
const libro = JSON.parse(crudo);
const cap = (s) => s.charAt(0).toUpperCase() + s.slice(1);
const saludos = [];
const faltan = [];
for (const n of libro.niveles) {
  const f = F[n.id];
  if (!f) { if (!n.figura) faltan.push(n.id); continue; }
  const dir = join(app, 'assets', 'figuras', n.id);
  mkdirSync(dir, { recursive: true });
  for (const capa of ['cuerpo', 'brazo_izq', 'brazo_der', 'cabeza', 'ojos']) writeFileSync(join(dir, `${capa}.svg`), f[capa]);
  const saludo = `Soy ${f.art} ${f.nombre}. ${n.silabas.map((s, i) => (i ? s : cap(s))).join(', ')}`;
  n.figura = { nombre: f.nombre, saludo };
  saludos.push(saludo);
}
if (faltan.length) console.error('Niveles sin figura:', faltan.join(' '));
let salida = JSON.stringify(libro, null, 1);
if (crlf) salida = salida.replace(/\n/g, '\r\n');
writeFileSync(rutaNiveles, salida + (crudo.endsWith('\n') ? (crlf ? '\r\n' : '\n') : ''));

const rutaFijos = join(raiz, 'tools', 'gen_voz', 'textos_fijos.json');
const fijosCrudo = readFileSync(rutaFijos, 'utf8');
const fcrlf = fijosCrudo.includes('\r\n');
const fijos = JSON.parse(fijosCrudo);
for (const s of saludos) if (!fijos.includes(s)) fijos.push(s);
let fs2 = JSON.stringify(fijos, null, 2);
if (fcrlf) fs2 = fs2.replace(/\n/g, '\r\n');
writeFileSync(rutaFijos, fs2 + (fijosCrudo.endsWith('\n') ? (fcrlf ? '\r\n' : '\n') : ''));

const rutaPub = join(app, 'pubspec.yaml');
let pub = readFileSync(rutaPub, 'utf8');
const eol = pub.includes('\r\n') ? '\r\n' : '\n';
for (const n of libro.niveles) {
  const linea = `    - assets/figuras/${n.id}/`;
  if (n.figura && !pub.includes(linea + eol)) pub = pub.replace(/(    - assets\/figuras\/p\/\r?\n)/, `$1${linea}${eol}`);
}
writeFileSync(rutaPub, pub);
console.log(`listo: ${saludos.length} figuras nuevas, ${libro.niveles.filter((n) => n.figura).length} en total`);
