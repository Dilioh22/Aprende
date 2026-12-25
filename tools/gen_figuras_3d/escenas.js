// Escenas en ciclo: las portadas de los mundos y los dibujos de palabras.
import { OBJETOS } from './objetos.js';
import { PALABRAS } from './palabras.js';
import { PALABRAS_1 } from './palabras_1.js';
import { PALABRAS_2 } from './palabras_2.js';
import { PALABRAS_3 } from './palabras_3.js';
import { PALABRAS_4 } from './palabras_4.js';

// Un dibujo puede ser solo sus medidas, o "medidas|ALTO|altura a la que mira".
const completa = (d) => {
  if (typeof d !== 'string') return d;
  const [, mide, alto, mira] = d.match(/^(.*?)(?:\|([\d.]*)\|([\d.]+))?$/s);
  return [mide, '', '', alto ? `#define ALTO ${alto}\n#define MIRA vec3(0.,${mira},0.)` : ''];
};

const portada = (n) => ({ archivo: `portada${n}.glsl`, w: 700, h: 500, seg: 4, fps: 15, salida: `brand/mundo${n}.webp` });
const palabra = (id, [mide, colores = '', funciones = '', defs = ''], base = '#define MESA') => ({
  w: 320, h: 320, seg: 3, fps: 12, salida: `palabras3d/${id}.webp`,
  glsl: `${base}\n${defs}\n//--\n${funciones}\nvec2 mapa(vec3 p){ vec2 r=vec2(1e3,0.); ${mide}\nreturn r; }
void pinta(vec3 p, float id, inout vec3 c, inout float br, inout float fe){ pintaCabeza(id,c,br); ${colores} }
vec3 fondo(vec2 uv, vec3 rd){ vec3 c=mix(hex(0xFFF1D2),hex(0xFFF9EC),smoothstep(.75,.1,length(uv)));
#ifdef FONDO
FONDO
#endif
return c; }`,
});
// Para contar: sin mesa ni fondo, y los cuadros en una sola imagen de 4x3.
const objeto = (id, p) => ({
  ...palabra(id, [p].flat(), '#define SIN_FONDO\n#define ALTO 2.35\n#define MIRA vec3(0.,1.05,0.)'),
  w: 220, h: 220, seg: 1, salida: `numeros/${id}.webp`, hoja: true,
});
export const ESCENAS = {
  mundo1: portada(1), mundo2: portada(2), mundo3: portada(3),
  ...Object.fromEntries(Object.entries({ ...PALABRAS, ...PALABRAS_1, ...PALABRAS_2, ...PALABRAS_3, ...PALABRAS_4 }).map(([id, p]) => [id, palabra(id, completa(p))])),
  ...Object.fromEntries(Object.entries(OBJETOS).map(([id, p]) => [`contar_${id}`, objeto(id, p)])),
};
