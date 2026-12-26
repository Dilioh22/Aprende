// Movimientos de cada estado de la figura. Todos empiezan y terminan en la
// misma pose de reposo, para poder encadenarlos sin saltos.
export const ESTADOS = {
  reposo: { seg: 3.2, fps: 15 },
  saludo: { seg: 2.4, fps: 20 },
  acierto: { seg: 1.0, fps: 20 },
  animo: { seg: 1.6, fps: 20 },
  fiesta: { seg: 2.8, fps: 20 },
};
export const PERSONAJES = { v: 0, m: 1, p: 2 };

/** Medidas del Oso; cada personaje cambia las suyas (`pose` en elenco.js). */
const MEDIDAS = {
  hombro: [0.36, 0.9], L: 0.26, pata: [0.24, 0.14, 0.06], a0: 0.55, d0: -0.4,
  giro: -0.2, flota: 0, ancho: 0, arriba: 0,
  cola: [[0.0, 0.40, -0.2], [0.18, 0.30, -0.32], [0.52, 0.30, -0.36], [0.76, 0.52, -0.33], [0.74, 0.82, -0.3], [0.54, 0.86, -0.28], [0.52, 0.70, -0.27]],
};
const DEL_TRIO = { 0: {}, 1: { L: 0.3 }, 2: { pata: [0.18, 0.05, 0.02] } };

const { sin, cos, PI, min, max, abs } = Math;
const suave = (a, b, x) => { const t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const meseta = (a, b, c, d, x) => suave(a, b, x) * (1 - suave(c, d, x));
const salto = (a, b, x) => (x <= a || x >= b ? 0 : 4 * ((x - a) / (b - a)) * (1 - (x - a) / (b - a)));
const golpe = (c, w, x) => { const d = (x - c) / w; return Math.exp(-d * d); };
const mix = (a, b, t) => a + (b - a) * t;

/** Brazo: `a` es el ángulo desde abajo (0) hacia arriba (PI); `d` dobla el codo. */
function brazo(M, lado, a, d, z = 0.1) {
  const L = M.L, s = lado ? 1 : -1;
  const c = [M.hombro[0] + L * sin(a), M.hombro[1] - L * cos(a), z * 0.4];
  const m = [c[0] + L * sin(a + d), c[1] - L * cos(a + d), z];
  const n = suave(0.7, 1.8, a);
  return { codo: [s * c[0], c[1], c[2]], mano: [s * m[0], m[1], m[2]], ala: [s * (1 - n), 0.05, n + 0.05] };
}

/**
 * `quien` es 0, 1 o 2 (los tres primeros) o las medidas de elenco.js.
 * `cambia(P, M, u)` ajusta la postura antes de calcular brazos y cola.
 */
export function pose(quien, estado, u, cambia) {
  const M = { ...MEDIDAS, ...(typeof quien === 'number' ? DEL_TRIO[quien] : quien) };
  const seg = ESTADOS[estado].seg, t = u * seg, w = 2 * PI * u;
  const P = {
    x: 0, y: 0, giro: M.giro, lado: 0, aplaste: 1, cab: [-0.05, 0, 0],
    a: [M.a0, M.a0], d: [M.d0, M.d0], z: [0.14, 0.14],
    pies: 0, parpadeo: 0, feliz: 0, boca: 0, ceja: 0, cola: 0,
  };
  if (estado === 'reposo') {
    P.aplaste = 1 + 0.014 * sin(2 * w);
    P.giro += 0.07 * sin(w);
    P.cab = [-0.05 + 0.10 * sin(w), 0.02 * sin(2 * w), 0.05 * sin(w)];
    P.a = P.a.map((a) => a + 0.05 * sin(2 * w));
    P.parpadeo = max(golpe(1.35, 0.075, t), golpe(2.6, 0.075, t));
    P.cola = sin(w);
  } else if (estado === 'saludo') {
    const e = meseta(0.05, 0.35, 1.95, 2.3, t);
    P.a[1] = mix(M.a0, 2.05 + M.arriba, e);
    P.d[1] = mix(M.d0, 0.12, e) + e * 0.42 * sin(2 * PI * 2.1 * (t - 0.35));
    P.cab = [-0.05 + 0.04 * e, -0.04 * e, -0.14 * e + 0.03 * e * sin(2 * PI * 1.05 * t)];
    P.lado = 0.04 * e;
    P.boca = 0.85 * meseta(0.15, 0.4, 1.8, 2.2, t);
    P.ceja = e; P.y = 0.05 * salto(0.1, 0.5, t);
    P.aplaste = 1 - 0.05 * golpe(0.1, 0.07, t) - 0.04 * golpe(0.55, 0.08, t);
    P.parpadeo = golpe(1.2, 0.075, t); P.cola = sin(2 * w) * suave(0, 0.3, t);
  } else if (estado === 'acierto') {
    const e = meseta(0.12, 0.28, 0.62, 0.92, t);
    P.y = 0.36 * salto(0.18, 0.66, t);
    P.aplaste = 1 - 0.13 * golpe(0.11, 0.07, t) + 0.07 * golpe(0.28, 0.08, t) - 0.12 * golpe(0.72, 0.06, t);
    P.a = [mix(M.a0, 2.2 + M.arriba, e), mix(M.a0, 2.2 + M.arriba, e)]; P.d = [mix(M.d0, 0.05, e), mix(M.d0, 0.05, e)];
    P.pies = salto(0.18, 0.66, t);
    P.parpadeo = P.feliz = meseta(0.12, 0.22, 0.74, 0.9, t);
    P.boca = meseta(0.14, 0.26, 0.7, 0.9, t);
    P.cab[1] = -0.10 * e; P.cola = sin(w) * 1.2;
  } else if (estado === 'animo') {
    const e = meseta(0.05, 0.35, 1.2, 1.55, t);
    P.a[1] = mix(M.a0, 1.35, e); P.d[1] = mix(M.d0, 1.35, e) + 0.22 * e * sin(2 * PI * 2.2 * t);
    P.z[1] = mix(0.14, 0.36, e);
    P.cab = [-0.05 + 0.05 * e, 0.09 * e * sin(2 * PI * 1.9 * (t - 0.3)), 0.15 * e];
    P.ceja = 0.9 * e; P.boca = 0.45 * e; P.lado = -0.03 * e;
    P.parpadeo = golpe(0.75, 0.075, t); P.cola = sin(w) * 0.7;
  } else {
    const e = meseta(0.12, 0.35, 2.35, 2.72, t);
    const s = [[0.2, 0.88, 0.42], [1.02, 1.52, 0.26], [1.64, 2.14, 0.26]];
    for (const [a, b, h] of s) {
      P.y += h * salto(a, b, t); P.pies += salto(a, b, t);
      P.aplaste += -0.07 * golpe(a - 0.06, 0.06, t) + 0.06 * golpe(a + 0.12, 0.08, t) - 0.05 * golpe(b + 0.05, 0.05, t);
    }
    P.giro += 2 * PI * suave(0.2, 0.92, t);
    const v = e * 0.28 * sin(2 * PI * 1.6 * t);
    P.a = [mix(M.a0, 2.15 + M.arriba, e) + v, mix(M.a0, 2.15 + M.arriba, e) - v]; P.d = [mix(M.d0, 0.05, e), mix(M.d0, 0.05, e)];
    P.lado = 0.09 * meseta(0.95, 1.2, 2.0, 2.3, t) * sin(2 * PI * 0.8 * (t - 0.95));
    P.parpadeo = P.feliz = meseta(0.12, 0.24, 2.3, 2.5, t);
    P.boca = meseta(0.15, 0.3, 2.3, 2.6, t);
    P.cab[2] = -P.lado; P.cola = sin(3 * w);
  }
  cambia?.(P, M, u);
  // Los que flotan (nube, globo) nunca se posan.
  if (M.flota) P.y += M.flota + 0.35 * M.flota * sin(w);
  const b = [0, 1].map((i) => brazo(M, i, P.a[i], P.d[i], P.z[i]));
  const pata = M.pata;
  const pie = [-1, 1].map((s) => [s * (pata[0] + 0.05 * P.pies), pata[1] - 0.03 * P.pies, pata[2] + 0.04 * P.pies]);
  // Cola: sale por detrás y asoma a la derecha.
  const curva = (a, b, c, d, t) => 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
  const guia = M.cola
    .map(([x, y, z], i) => [x + 0.05 * suave(0, 3, i) + 0.018 * i * P.cola, y + 0.006 * i * P.cola, z]);
  const cola = Array.from({ length: 12 }, (_, i) => {
    const v = (i / 11) * (guia.length - 1), k = min(guia.length - 2, Math.floor(v)), en = (j) => guia[max(0, min(guia.length - 1, j))];
    return [0, 1, 2].map((e) => curva(en(k - 1)[e], en(k)[e], en(k + 1)[e], en(k + 2)[e], v - k));
  });
  const hom = [-1, 1].map((s) => [s * M.hombro[0], M.hombro[1], 0]);
  return { ...P, hom, codo: b.map((q) => q.codo), mano: b.map((q) => q.mano), ala: b.map((q) => q.ala), pie, colaPts: cola };
}
