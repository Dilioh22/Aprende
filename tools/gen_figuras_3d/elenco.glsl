// Cuerpo, cara y pintura comunes a los demás personajes. Cada uno (elenco.js)
// ajusta medidas y colores con #define y añade lo suyo en tres funciones:
//   cabeza3d(h, a, c, r)  c = piel de la cabeza; r = piezas de otro color
//   cuerpo3d(p, d, r)     d = piel del cuerpo
//   pinta(id, p, h, a, enCab, c)
// h es la cabeza (o el objeto entero) centrada en 0; a = h con x en positivo.
#ifndef CUELLO
#define CUELLO vec3(0.,1.05,0.)
#endif
#ifndef SUBE
#define SUBE vec3(0.,.37,.02)
#endif
#ifndef GIRA
#define GIRA 1.
#endif
#ifndef RC
#define RC vec3(.52,.48,.46)
#endif
#ifndef OJO
#define OJO vec3(.19,.05,.425)
#endif
#ifndef OJO_R
#define OJO_R vec2(.078,.098)
#endif
#ifndef TORSO
#define TORSO vec3(.45,.50,.40)
#endif
#ifndef TORSO_Y
#define TORSO_Y .62
#endif
#ifndef PANZA
#define PANZA vec2(.29,.34)
#endif
#ifndef BRAZO_R
#define BRAZO_R .125
#endif
#ifndef PIERNA_R
#define PIERNA_R .16
#endif
#ifndef BOCA
#define BOCA vec3(-.20,.12,2.6)
#endif
#ifndef TINTA
#define TINTA hex(0x4A2418)
#endif
#ifndef COL_CUERPO
#define COL_CUERPO PELO
#endif
#ifndef MEJILLA
#define MEJILLA hex(0xFF7F72)
#endif
#ifndef LUNAR
#define LUNAR vec3(1.)
#endif
#ifndef C1
#define C1 vec3(.5)
#endif
#ifndef C2
#define C2 vec3(.5)
#endif
#ifndef C3
#define C3 vec3(.5)
#endif
#ifndef C4
#define C4 vec3(.5)
#endif
#ifndef METAL
#define METAL hex(0xFFC52E)
#endif
#ifndef COLA_ID
#define COLA_ID 1.
#endif

// Gestos de emociones.js: el resto de los personajes no los usa.
#ifdef GESTO
uniform vec3 uGesto;    // boca: curva, ancho, abertura
uniform vec2 uCejas;    // inclinación hacia el centro, altura
uniform vec3 uCara;     // tamaño del ojo, lágrima (0 a 1; -1 sin ella), rubor
#define OJO_GESTO uCara.x
#else
#define OJO_GESTO 1.
#endif

float caja(vec3 p, vec3 b, float r){ vec3 q=abs(p)-b+r; return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r; }
float cil(vec3 p, float R, float H, float r){ vec2 q=vec2(length(p.xz)-R,abs(p.y)-H)+r; return length(max(q,0.))+min(max(q.x,q.y),0.)-r; }
float cono(vec3 p, float R0, float R1, float H, float r){ // de R0 (abajo) a R1 (arriba)
  float k=clamp(p.y/H*.5+.5,0.,1.), R=mix(R0,R1,k), s=(R0-R1)/(2.*H);
  vec2 q=vec2((length(p.xz)-R)/sqrt(1.+s*s),abs(p.y)-H)+r; return length(max(q,0.))+min(max(q.x,q.y),0.)-r; }
float elipR(vec3 p, vec3 r, float a){ p.xy=rot(a)*p.xy; return elip(p,r); }
float punta(vec3 p, vec3 a, vec3 b, float r, float fino){ // oreja en punta, plana de frente
  p.z=(p.z-a.z)/fino+a.z; return cap(p,a,b,r,.02)*fino; }
void bigotes(vec3 a, inout vec2 r, vec3 o){
  une(r,cap(a,o,o+vec3(.30,.05,-.10),.011,.006),8.);
  une(r,cap(a,o+vec3(0.,-.05,0.),o+vec3(.29,-.07,-.10),.011,.006),8.); }
void hocico(vec3 h, inout vec2 r, vec3 o, vec3 t){ une(r,elip(h-o,t),2.); }
void nariz(vec3 h, inout vec2 r, vec3 o, vec3 t){ une(r,elip(h-o,t),4.); }
float redondas(vec3 a, vec3 o, float R, float h_){ // orejas redondas con hueco
  float d=elip(a-o,vec3(R,R,R*.52)); return max(d,-elip(a-o-vec3(.01,0.,R*.62),vec3(R*.62,R*.62,R*.4))*h_+(1.-h_)*-9.); }

void cabeza3d(vec3 h, vec3 a, inout float c, inout vec2 r);
void cuerpo3d(vec3 p, inout float d, inout vec2 r);
void pinta(float id, vec3 p, vec3 h, vec3 a, float enCab, inout vec3 c);

vec3 aCabeza(vec3 p){
  p -= CUELLO;
  p.xy = rot(uCabeza.z*GIRA)*p.xy;
  p.xz = rot(uCabeza.x*GIRA)*p.xz;
  p.yz = rot(uCabeza.y*GIRA)*p.yz;
  return p - SUBE;
}
float brazo(vec3 p, int i){
#ifdef ALAS
  vec3 u = uMano[i]-uHom[i]; float L=length(u); u/=L;
  vec3 n = normalize(uAla[i]-u*dot(uAla[i],u)), w = cross(u,n), q = p-(uHom[i]+uMano[i])*.5;
  q = vec3(dot(q,w),dot(q,u),dot(q,n)); q.x *= 1.+.35*q.y/L;
  return elip(q,vec3(ALAS,L*.62,.085));
#else
  float b = min(cap(p,uHom[i],uCodo[i],BRAZO_R*1.05,BRAZO_R*.95), cap(p,uCodo[i],uMano[i],BRAZO_R*.95,BRAZO_R*.92));
  return smin(b, length(p-uMano[i])-BRAZO_R*1.08, .05);
#endif
}
float pierna(vec3 p, int i){
  float s = i==0?-1.:1.;
#ifdef PATAS_AVE
  vec3 f = p-uPie[i]-vec3(0.,0.,.10);
  float d = elip(f,vec3(.12,.05,.15));
  for(int k=-1;k<=1;k++) d = smin(d, cap(f,vec3(0.),vec3(float(k)*.12,0.,.17-.03*abs(float(k))),.05,.035), .06);
  return min(d, cap(p,vec3(uPie[i].x*.9,.42,0.),uPie[i],.05,.045));
#else
  float d = cap(p,vec3(uPie[i].x*.92,uPie[i].y+.24,.02),uPie[i],PIERNA_R*1.1,PIERNA_R*.92);
  return smin(d, elip(p-uPie[i]-vec3(0.,.01,.10),vec3(PIERNA_R,PIERNA_R*.86,PIERNA_R*1.35)), .06);
#endif
}
vec2 mapa(vec3 pm){
  vec3 p = aLocal(pm), h = aCabeza(p), a = vec3(abs(h.x),h.yz);
  vec2 r = vec2(1e3,0.);
  float d = 1e3;
#ifndef SIN_CUERPO
  d = elip(p-vec3(0.,TORSO_Y,0.),TORSO);
#endif
  cuerpo3d(p,d,r);
  for(int i=0;i<2;i++){
#ifndef SIN_BRAZOS
#ifdef BRAZO_ID
    une(r, brazo(p,i), BRAZO_ID);
#else
    d = smin(d, brazo(p,i), .025);
#endif
#endif
#ifndef SIN_PIES
#ifdef PIE_ID
    une(r, pierna(p,i), PIE_ID);
#else
    d = smin(d, pierna(p,i), .06);
#endif
#endif
  }
#ifdef COLA
  float co=1e3;
  for(int i=min(int(uRes.x),0);i<11;i++){
    float t0=float(i)/11., t1=float(i+1)/11.;
    float x = cap(p,uCola[i],uCola[i+1],COLA(t0),COLA(t1));
#ifdef COLA_PUNTA
    if(t0>.62){ une(r,x,COLA_PUNTA); continue; }
#endif
    co = smin(co,x,.03);
  }
  if(COLA_ID==1.) d = smin(d,co,.04); else une(r,co,COLA_ID);
#endif
  float c = 1e3;
#ifndef SIN_CABEZA
  c = elip(h,RC);
#endif
  cabeza3d(h,a,c,r);
#ifdef SIN_CUERPO
  d = min(d,c);
#else
  d = smin(d,c,.05);
#endif
  une(r,d,1.);
#ifdef PANO
  vec3 t = p-vec3(0.,1.0,.015); t.yz = rot(-.12)*t.yz;
  float pan = toro(t*vec3(1.,.85,1.05),.335,.082);
  vec3 k = p-vec3(-.17,.93,.39);
  pan = smin(pan, length(k)-.075, .04);
  pan = smin(pan, elip(vec3(rot(.45)*(k.xy-vec2(-.06,-.13)),k.z-.01),vec3(.065,.14,.035)), .04);
  pan = smin(pan, elip(vec3(rot(-.35)*(k.xy-vec2(.06,-.13)),k.z-.02),vec3(.06,.13,.035)), .04);
  une(r,pan,3.);
#endif
  vec3 o = a-OJO;
  o.y += uFeliz*uParpadeo*9.*o.x*o.x - uFeliz*uParpadeo*.02;
  une(r, elip(o,vec3(OJO_R.x*OJO_GESTO,mix(OJO_R.y*OJO_GESTO,.017,uParpadeo),.05)), 5.);
#ifdef GESTO
  une(r, cap(a,OJO+vec3(-.075,.165+uCejas.y-uCejas.x,-.012),OJO+vec3(.075,.165+uCejas.y+uCejas.x,-.055),.024,.018), 8.);
  if(uCara.y>=0.){ vec3 g=a-OJO-vec3(.02,-.10-.26*uCara.y,.02-.06*uCara.y); float s=smoothstep(0.,.15,uCara.y)*(1.-smoothstep(.85,1.,uCara.y));
    if(s>.05) une(r, smin(length(g)-.046*s,cap(g,vec3(0.),vec3(0.,.085*s,0.),.03*s,.006),.02), 16.); }
#elif defined(CEJAS)
  une(r, cap(a,OJO+vec3(-.035,.160+uCeja*.05,-.035),OJO+vec3(.05,.151+uCeja*.035,-.07),.017,.012), 8.);
#endif
#ifdef PESTANAS
  if(uParpadeo<.5) for(int i=0;i<2;i++) une(r, cap(a,OJO+vec3(.05,.065-.05*float(i),.02),OJO+vec3(.125,.10-.065*float(i),.0),.010,.006), 8.);
#endif
  return vec2(r.x*min(uAplaste,1./sqrt(uAplaste))*.94, r.y);
}

vec3 boca(vec3 base, vec3 h){
  float y0=BOCA.x, w=BOCA.y, k=BOCA.z, ab = smoothstep(0.,.25,uBoca), x = h.x/w, arriba = y0 + k*h.x*h.x;
  float g = abs(h.x)<w ? abs(h.y-arriba) : length(vec2(abs(h.x)-w, h.y-(y0+k*w*w)));
  vec3 c = mix(base, TINTA, linea(g,.013));
  float hondo = min(w*1.3,.17), fondo = uBoca*hondo*sqrt(max(1.-x*x,0.)), dentro = min(arriba-h.y, h.y-(arriba-fondo));
  if(abs(x)<1.){
    vec3 in_ = mix(hex(0x7A1F24), hex(0xF0787C), smoothstep(.0,.02,hondo*.5-length((h.xy-vec2(0.,y0-uBoca*hondo))*vec2(.8,1.))));
    c = mix(c, in_, ab*smoothstep(-.002,.006,dentro));
  }
  return c;
}
#ifdef GESTO
/// Boca de un gesto: una línea hacia abajo o, abierta, un óvalo oscuro.
vec3 bocaGesto(vec3 base, vec3 h){
  float w=uGesto.y, k=uGesto.x, y0=BOCA.x-.02-.6*k*w*w;
  if(uGesto.z>.01){
    vec2 q=h.xy-vec2(0.,BOCA.x-.05); q.y-=k*q.x*q.x;
    float d=length(q/vec2(w,.045+.075*uGesto.z))-1.;
    vec3 in_=mix(hex(0x7A1F24),hex(0xF0787C),smoothstep(.02,-.02,length((q-vec2(0.,-.03-.06*uGesto.z))*vec2(.8,1.))-.05));
    return mix(mix(base,TINTA,smoothstep(.16,.10,d)),in_,smoothstep(.04,-.04,d));
  }
  float g = abs(h.x)<w ? abs(h.y-y0-k*h.x*h.x) : length(vec2(abs(h.x)-w,h.y-(y0+k*w*w)));
  return mix(base,TINTA,linea(g,.018));
}
#endif
float disco(vec2 p, float R){ return smoothstep(.01,-.01,length(p)-R); }

vec3 color(vec3 pm, float id, out float brillo, out float felpa){
  vec3 p=aLocal(pm), h=aCabeza(p), a=vec3(abs(h.x),h.yz);
  brillo=.06; felpa=1.;
#ifdef SIN_CUERPO
  float enCab = 1.;
#else
  float enCab = elip(h,RC*1.15) < elip(p-vec3(0.,TORSO_Y,0.),TORSO) ? 1. : 0.;
  for(int i=0;i<2;i++) if(brazo(p,i)<.02) enCab=0.;
#endif
  vec3 c;
  if(id<2.5){
    if(id<1.5){
      c = mix(COL_CUERPO, PELO, enCab);
#ifdef LISO
      brillo=LISO; felpa=.25;
#endif
#ifdef CLARO
      c = mix(c, CLARO, (1.-enCab)*step(.1,p.z)*smoothstep(.02,-.02,elip(vec3(p.x,p.y-TORSO_Y+.06,0.),vec3(PANZA,1.))));
#endif
#ifdef PIEL_MANOS
      for(int i=0;i<2;i++) c = mix(c, PELO, smoothstep(.01,-.01,length(p-uMano[i])-BRAZO_R*1.35));
#endif
    } else c = HOCICO;
    pinta(id,p,h,a,enCab,c);
    if(enCab>.5||id>1.5){
#ifdef GESTO
      c = mix(c, hex(0xE23A2A), .42*max(uCara.z,0.));
      if(h.z>.1) c = uGesto.y>0. ? bocaGesto(c,h) : boca(c,h);
#else
      if(h.z>.1) c = boca(c,h);
#endif
      if(id<1.5) c = mix(c, MEJILLA, step(.1,h.z)*.55*smoothstep(.09,.03,length((a.xy-vec2(OJO.x+.13,OJO.y-.15))*vec2(1.,1.25))));
    }
    return c;
  }
  if(id<3.5){ brillo=.12;
#ifdef PANO
    c=PANO;
#endif
    return mix(c,LUNAR,.9*smoothstep(.17,.13,length(fract(vec2(atan(p.x,p.z)*3.2,p.y*6.5+.2))-.5))); }
  if(id<4.5){ brillo=.8; felpa=0.;
#ifdef NARIZ
    return NARIZ;
#else
    return hex(0x2A1712);
#endif
  }
  if(id<5.5){
    brillo=1.; felpa=0.; vec2 o=vec2(h.x-sign(h.x)*OJO.x,h.y-OJO.y); float e=OJO_R.x/.078, ab = 1.-smoothstep(.2,.5,uParpadeo);
#ifdef ESCLERA
    c = vec3(.95); c = mix(c, hex(0x1A0F0C), ab*smoothstep(.006,-.006,length(o-vec2(.008,0.))-.052*e));
#else
    c = mix(hex(0x1A0F0C), hex(0x5B3420), smoothstep(-.01,-.075,o.y)*(1.-uParpadeo));
#endif
    c = mix(c, vec3(1.6), ab*smoothstep(.004,-.004,length(o-vec2(-.022,.034)*e)-.024*e));
    c = mix(c, vec3(1.2), ab*smoothstep(.004,-.004,length(o-vec2(.024,-.03)*e)-.011*e));
    return c;
  }
  if(id<6.5){ brillo=.35; felpa=.2;
#ifdef PICO
    c=PICO;
#else
    c=hex(0xFF8A1E);
#endif
    pinta(id,p,h,a,enCab,c); return c; }
  if(id<7.5){ brillo=.2; felpa=0.; return hex(0x9A2A2C); }
  if(id<8.5){ felpa=0.; return hex(0x3A2418); }
  if(id>15.5){ brillo=1.; felpa=0.; return hex(0x7CCBFF); }
  if(id>13.5){ brillo=.75; felpa=0.; c=METAL; pinta(id,p,h,a,enCab,c); return c; }
  brillo=.12;
  c = id<10.5?C1:id<11.5?C2:id<12.5?C3:C4;
  pinta(id,p,h,a,enCab,c);
  return c;
}
