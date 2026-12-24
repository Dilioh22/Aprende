// Escenas en ciclo: las portadas de los mundos y los dibujos de palabras.
import { PALABRAS } from './palabras.js';

const portada = (n) => ({ archivo: `portada${n}.glsl`, w: 700, h: 500, seg: 4, fps: 15, salida: `brand/mundo${n}.webp` });
const palabra = (id, [mide, colores = '', funciones = '', defs = '']) => ({
  w: 320, h: 320, seg: 3, fps: 12, salida: `palabras3d/${id}.webp`,
  glsl: `#define MESA\n${defs}\n//--\n${funciones}\nvec2 mapa(vec3 p){ vec2 r=vec2(1e3,0.); ${mide}\nreturn r; }
void pinta(vec3 p, float id, inout vec3 c, inout float br, inout float fe){ pintaCabeza(id,c,br); ${colores} }
vec3 fondo(vec2 uv, vec3 rd){ vec3 c=mix(hex(0xFFF1D2),hex(0xFFF9EC),smoothstep(.75,.1,length(uv)));
#ifdef FONDO
FONDO
#endif
return c; }`,
});
export const ESCENAS = {
  mundo1: portada(1), mundo2: portada(2), mundo3: portada(3),
  ...Object.fromEntries(Object.entries(PALABRAS).map(([id, p]) => [id, palabra(id, p)])),
};
