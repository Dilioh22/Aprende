// Las caras de Emociones: tres personajes con seis gestos cada uno.
//   node render.mjs --emociones                    los clips, en app/assets/emociones
//   node render.mjs --emociones --hoja hoja.png --muestras 1     solo fotos
// El gesto va en los uniforms de GESTO (elenco.glsl); el cuerpo, en `cuerpo`.
import { ELENCO } from './elenco.js';

const H = (c) => `hex(0x${c})`;
const CARA = { HOCICO: '', PIEL_MANOS: '1', RC: 'vec3(.47,.46,.44)', OJO: 'vec3(.18,.02,.405)', BOCA: 'vec3(-.21,.12,2.8)', PIE_ID: '11.', TORSO: 'vec3(.34,.46,.30)', BRAZO_R: '.105', PIERNA_R: '.14' };
const gente = (piel, def) => ({ ...CARA, PELO: H(piel), HOCICO: H(piel), ...def });
const NARIZ_OREJAS = 'c=smin(c,length(h-vec3(0.,-.085,.435))-.045,.035);c=smin(c,elip(a-vec3(.465,-.03,-.02),vec3(.07,.10,.055)),.03);';
const poseGente = { hombro: [0.32, 0.92], L: 0.25, pata: [0.17, 0.12, 0.04] };

export const GENTE = {
  nino: { def: gente('E3A777', { COL_CUERPO: H('2F9E8F'), C1: H('3B2418'), C2: H('3A64B8') }),
    cabeza: `${NARIZ_OREJAS}{float m=max(elip(h-vec3(0.,.06,-.05),vec3(.505,.49,.475)),-elip(h-vec3(0.,-.20,.40),vec3(.50,.44,.46)));m=smin(m,cap(h,vec3(-.16,.46,.16),vec3(.16,.50,.22),.09,.05),.06);m=smin(m,cap(h,vec3(.02,.50,0.),vec3(.12,.62,.02),.06,.02),.05);une(r,m*.85,10.);}`,
    cuerpo: 'une(r,elip(p-vec3(0.,.36,0.),vec3(.335,.20,.285)),11.);', pose: poseGente },
  nina: { def: gente('F6C9A0', { COL_CUERPO: H('F0587F'), PESTANAS: '1', C1: H('8A4A22'), C2: H('F6C9A0'), C3: H('F0587F'), C4: H('FFC928') }),
    cabeza: `${NARIZ_OREJAS}{float m=max(elip(h-vec3(0.,.05,-.05),vec3(.51,.50,.48)),-elip(h-vec3(.04,-.18,.40),vec3(.45,.45,.46)));m=smin(m,smin(length(a-vec3(.60,.16,-.06))-.17,cap(a,vec3(.62,.10,-.06),vec3(.68,-.22,-.02),.13,.04),.06),.03);une(r,m*.85,10.);une(r,length(a-vec3(.485,.20,-.05))-.075,13.);}`,
    cuerpo: 'une(r,cono(p-vec3(0.,.48,0.),.46,.24,.20,.04)-.012*sin(atan(p.x,p.z)*9.),12.);', pose: poseGente },
  gato: ELENCO.g,
};

const { sin, PI, abs } = Math;
const golpe = (c, w, x) => Math.exp(-(((x - c) / w) ** 2));

// boca: [curva, ancho, abertura]; ceja: [inclinación hacia el centro, altura];
// ojo: tamaño; lagrima: 0 sin lágrimas; rubor: cara roja.
export const EMOCIONES = {
  alegre: { gesto: { ceja: [-0.012, 0.03] }, cuerpo(P, M, u) {
    const w = 2 * PI * u, s = abs(sin(w));
    P.y = 0.16 * s; P.aplaste = 1 + 0.04 * (s - 0.5); P.boca = 0.95; P.parpadeo = 0;
    P.a = [2.15 + 0.15 * sin(2 * w), 2.15 - 0.15 * sin(2 * w)]; P.d = [0.05, 0.05]; P.cab = [0.02, -0.06, 0.08 * sin(w)];
  } },
  triste: { gesto: { boca: [-3.4, 0.11, 0], ceja: [-0.055, 0.015], ojo: 0.92, lagrima: 1 }, cuerpo(P, M, u) {
    const w = 2 * PI * u;
    P.a = [0.12, 0.12]; P.d = [-0.05, -0.05]; P.cab = [0.03 * sin(w), 0.15, 0.10]; P.aplaste = 0.965 + 0.012 * sin(w);
    P.parpadeo = 0.22;
  } },
  enojado: { gesto: { boca: [-3.0, 0.12, 0], ceja: [0.075, -0.045], ojo: 0.95, rubor: 1 }, cuerpo(P, M, u) {
    const w = 2 * PI * u;
    P.a = [1.05, 1.05]; P.d = [-2.05, -2.05]; P.z = [0.20, 0.20]; P.cab = [0.02 * sin(4 * w), 0.07, 0.015 * sin(6 * w)];
    P.aplaste = 1 + 0.018 * sin(2 * w); P.parpadeo = 0.12; P.giro = -0.08;
  } },
  asustado: { gesto: { boca: [-2.0, 0.12, 0.45], ceja: [-0.05, 0.075], ojo: 1.28 }, cuerpo(P, M, u) {
    const w = 2 * PI * u;
    P.a = [1.15, 1.15]; P.d = [1.75, 1.75]; P.z = [0.36, 0.36]; P.x = 0.014 * sin(8 * w);
    P.cab = [0.03 * sin(8 * w), -0.03, 0]; P.aplaste = 0.97; P.parpadeo = 0;
  } },
  sorprendido: { gesto: { boca: [0, 0.072, 1], ceja: [-0.008, 0.10], ojo: 1.22 }, cuerpo(P, M, u) {
    const w = 2 * PI * u, s = 0.5 + 0.5 * sin(w);
    P.a = [1.35 + 0.08 * s, 1.35 + 0.08 * s]; P.d = [0.75, 0.75]; P.cab = [0, -0.09 - 0.03 * s, 0]; P.aplaste = 1.02 + 0.02 * s;
    P.parpadeo = golpe(0.75, 0.03, u);
  } },
  tranquilo: { gesto: { ceja: [-0.004, 0.0] }, cuerpo(P, M, u) {
    const w = 2 * PI * u;
    P.a = [0.45, 0.45]; P.d = [-0.75, -0.75]; P.z = [0.30, 0.30]; P.feliz = -1; P.parpadeo = 1;
    P.cab = [0.02 * sin(w), 0.02 * sin(w), 0.05]; P.aplaste = 1 + 0.02 * sin(w); P.boca = 0;
  } },
};
for (const e of Object.values(EMOCIONES)) Object.assign(e, { seg: 2.4, fps: 12 });
