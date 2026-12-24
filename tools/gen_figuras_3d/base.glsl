// Personajes 3D de Silabilandia, modelados con campos de distancia.
// Se arma en pagina.html: base + (trio | elenco con su personaje) + luz.
precision highp float;
out vec4 salida;
uniform vec2 uRes;
uniform vec4 uRaiz;      // x, y, giro, inclinación
uniform float uAplaste;  // 1 = normal, <1 aplastado, >1 estirado
uniform vec3 uCabeza;    // giro, cabeceo, ladeo
uniform vec3 uHom[2], uCodo[2], uMano[2], uPie[2], uAla[2]; // 0 = izquierda, 1 = derecha
uniform float uParpadeo, uFeliz, uBoca, uCeja;
uniform vec3 uCola[12];

const float PI = 3.14159265;
mat2 rot(float a){ float c=cos(a), s=sin(a); return mat2(c,-s,s,c); }
float elip(vec3 p, vec3 r){ float a=length(p/r), b=length(p/(r*r)); return a*(a-1.)/max(b,1e-4); }
float cap(vec3 p, vec3 a, vec3 b, float r1, float r2){
  vec3 pa=p-a, ba=b-a; float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.);
  return length(pa-ba*h)-mix(r1,r2,h);
}
float smin(float a, float b, float k){ float h=max(k-abs(a-b),0.)/k; return min(a,b)-h*h*k*.25; }
float toro(vec3 p, float R, float r){ return length(vec2(length(p.xz)-R,p.y))-r; }

vec3 aLocal(vec3 p){
  p.xy -= uRaiz.xy;
  p.xz = rot(uRaiz.z)*p.xz;
  p.y -= .6; p.xy = rot(uRaiz.w)*p.xy; p.y += .6;
  float e = 1./sqrt(uAplaste);
  return vec3(p.x/e, p.y/uAplaste, p.z/e);
}
void une(inout vec2 r, float d, float id){ if(d<r.x) r=vec2(d,id); }
vec3 hex(int c){ vec3 v=vec3(float((c>>16)&255),float((c>>8)&255),float(c&255))/255.; return pow(v,vec3(2.2)); }
float linea(float d, float g){ return 1.-smoothstep(g-.005,g+.005,d); }

