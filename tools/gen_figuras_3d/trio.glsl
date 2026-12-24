// Oso (PJ 0), Mono (PJ 1) y Pato (PJ 2).
const vec3 CUELLO = vec3(0.,1.05,0.);
vec3 aCabeza(vec3 p){
  p -= CUELLO;
  p.xy = rot(uCabeza.z)*p.xy;
  p.xz = rot(uCabeza.x)*p.xz;
  p.yz = rot(uCabeza.y)*p.yz;
  return p - vec3(0.,.37,.02);
}

#if PJ==0
const vec3 RC = vec3(.54,.49,.48);
const vec3 OJO = vec3(.195,.05,.445);
#elif PJ==1
const vec3 RC = vec3(.50,.47,.45);
const vec3 OJO = vec3(.16,.07,.425);
#else
const vec3 RC = vec3(.46,.45,.43);
const vec3 OJO = vec3(.20,.07,.385);
#endif


// id: 1 pelo/pluma, 2 hocico, 3 pañuelo, 4 nariz, 5 ojo, 6 pico/patas, 7 boca, 8 ceja
vec2 mapa(vec3 pm){
  vec3 p = aLocal(pm);
  vec3 h = aCabeza(p);
  vec2 r = vec2(1e3,0.);
  float d;
#if PJ==2
  d = elip(p-vec3(0.,.60,-.03), vec3(.45,.46,.47));
  d = smin(d, cap(p,vec3(0.,.62,-.34),vec3(0.,.92,-.64),.17,.04), .16);
#else
  d = elip(p-vec3(0.,.62,0.), vec3(.45,.50,.40));
#endif
  for(int i=0;i<2;i++){
    float s = i==0?-1.:1.;
    vec3 hom = vec3(s*.36,.90,0.);
#if PJ==2
    vec3 u = uMano[i]-hom; float L=length(u); u/=L;
    vec3 n = normalize(uAla[i]-u*dot(uAla[i],u)); vec3 w = cross(u,n);
    vec3 q = p-(hom+uMano[i])*.5;
    q = vec3(dot(q,w),dot(q,u),dot(q,n));
    q.x *= 1.+.35*q.y/L;
    d = smin(d, elip(q,vec3(.21,L*.62,.085)), .05);
    une(r, cap(p,vec3(s*.17,.25,0.),uPie[i],.055,.05), 6.);
    vec3 f = p-uPie[i]-vec3(0.,0.,.10);
    float pie = elip(f,vec3(.13,.05,.17));
    pie = smin(pie, cap(f,vec3(0.),vec3(-.12,0.,.15),.05,.04), .06);
    pie = smin(pie, cap(f,vec3(0.),vec3(0.,0.,.19),.05,.04), .06);
    pie = smin(pie, cap(f,vec3(0.),vec3(.12,0.,.15),.05,.04), .06);
    une(r, pie, 6.);
#else
    float b = min(cap(p,hom,uCodo[i],.135,.12), cap(p,uCodo[i],uMano[i],.12,.115));
    b = smin(b, length(p-uMano[i])-.135, .05);
    d = smin(d, b, .025);
    float pi = cap(p,vec3(s*.22,.36,.03),uPie[i],.18,.15);
    pi = smin(pi, elip(p-uPie[i]-vec3(0.,.01,.10),vec3(.165,.14,.22)), .06);
    d = smin(d, pi, .06);
#endif
  }
#if PJ==1
  for(int i=0;i<11;i++) d = smin(d, cap(p,uCola[i],uCola[i+1],.062,.062), .03);
#endif
  // Cabeza
  float c = elip(h, RC);
  vec3 a = vec3(abs(h.x),h.yz);
#if PJ==0
  c = smin(c, elip(h-vec3(0.,-.12,.10),vec3(.50,.36,.40)), .1);
  float ore = elip(a-vec3(.385,.40,-.03), vec3(.18,.18,.10));
  ore = max(ore, -(elip(a-vec3(.39,.405,.09),vec3(.11,.11,.07))));
  c = smin(c, ore, .04);
  une(r, elip(h-vec3(0.,-.15,.42),vec3(.225,.165,.17)), 2.);
  une(r, elip(h-vec3(0.,-.065,.575),vec3(.082,.056,.05)), 4.);
#elif PJ==1
  float ore = elip(a-vec3(.53,.0,-.03), vec3(.18,.19,.09));
  ore = max(ore, -(elip(a-vec3(.55,.0,.08),vec3(.115,.125,.07))));
  c = smin(c, ore, .04);
  c = smin(c, elip(h-vec3(0.,-.18,.30),vec3(.29,.20,.22)), .08);
  c = smin(c, cap(h,vec3(0.,.42,.05),vec3(.02,.60,.10),.07,.02), .06);
  c = smin(c, cap(h,vec3(-.05,.42,.05),vec3(-.12,.55,.10),.06,.02), .05);
  c = smin(c, cap(h,vec3(.05,.42,.05),vec3(.14,.54,.08),.06,.02), .05);
#else
  c = smin(c, cap(h,vec3(0.,.40,-.02),vec3(.02,.60,-.04),.055,.025), .05);
  c = smin(c, cap(h,vec3(-.02,.40,-.02),vec3(-.12,.54,-.05),.05,.022), .05);
  c = smin(c, cap(h,vec3(.02,.40,-.02),vec3(.14,.52,-.06),.05,.022), .05);
  vec3 q = h-vec3(0.,-.105,.44); q.yz = rot(.22*uBoca+.08)*q.yz;
  q.y -= 1.1*q.x*q.x; // las comisuras suben: sonríe
  float pico = elip(q,vec3(.205,.055,.21));
  pico = smin(pico, elip(q-vec3(0.,.03,-.03),vec3(.09,.06,.12)), .05);
  une(r, pico, 6.);
  q = h-vec3(0.,-.15,.40); q.yz = rot(-.55*uBoca)*q.yz; q.y -= 1.1*q.x*q.x;
  une(r, elip(q-vec3(0.,-.015,0.),vec3(.165,.035,.17)), 6.);
  une(r, elip(h-vec3(0.,-.15-.03*uBoca,.40),vec3(.13,.02+.05*uBoca,.10)), 7.);
#endif
  d = smin(d, c, .05);
  une(r, d, 1.);
  // Pañuelo del color del nivel
  vec3 t = p-vec3(0.,1.0,.015); t.yz = rot(-.12)*t.yz;
  float pan = toro(t*vec3(1.,.85,1.05),.335,.082);
  vec3 k = p-vec3(-.17,.93,.39);
  pan = smin(pan, length(k)-.075, .04);
  pan = smin(pan, elip(vec3(rot(.45)*(k.xy-vec2(-.06,-.13)),k.z-.01),vec3(.065,.14,.035)), .04);
  pan = smin(pan, elip(vec3(rot(-.35)*(k.xy-vec2(.06,-.13)),k.z-.02),vec3(.06,.13,.035)), .04);
  une(r, pan, 3.);
  // Ojos: al cerrarse quedan en un arco
  vec3 o = a-OJO;
  o.y += uFeliz*uParpadeo*9.*o.x*o.x - uFeliz*uParpadeo*.02;
  une(r, elip(o,vec3(.078,mix(.098,.017,uParpadeo),.05)), 5.);
#if PJ!=2
  une(r, cap(a,vec3(OJO.x-.03,.225+uCeja*.05,OJO.z-.035),vec3(OJO.x+.055,.205+uCeja*.035,OJO.z-.07),.017,.012), 8.);
#endif
  return vec2(r.x*min(uAplaste,1./sqrt(uAplaste)), r.y);
}

#if PJ==0
#define PELO hex(0xB5783C)
#define CLARO hex(0xF3D7AC)
#define PANO hex(0x8A5CF0)
#elif PJ==1
#define PELO hex(0x8A4F2E)
#define CLARO hex(0xF6CFA2)
#define PANO hex(0xF0414F)
#else
#define PELO hex(0xF9B912)
#define CLARO hex(0xFFF0A6)
#define PANO hex(0x2FA8E8)
#endif

// Boca pintada sobre el hocico: línea sonriente que se abre con uBoca.
vec3 boca(vec3 base, vec3 h, float y0, float w, float k){
  float ab = smoothstep(0.,.25,uBoca);
  float x = h.x/w, arriba = y0 + k*h.x*h.x;
  float g = abs(h.x)<w ? abs(h.y-arriba) : length(vec2(abs(h.x)-w, h.y-(y0+k*w*w)));
  vec3 c = mix(base, hex(0x4A2418), linea(g,.013));
  float fondo = uBoca*.15*sqrt(max(1.-x*x,0.));
  float dentro = min(arriba-h.y, h.y-(arriba-fondo));
  if(abs(x)<1.) {
    vec3 int_ = mix(hex(0x7A1F24), hex(0xF0787C), smoothstep(.0,.02,.075-length((h.xy-vec2(0.,y0-uBoca*.15))*vec2(.8,1.))));
    c = mix(c, int_, ab*smoothstep(-.002,.006,dentro));
  }
  return c;
}

vec3 color(vec3 pm, float id, out float brillo, out float felpa){
  vec3 p=aLocal(pm), h=aCabeza(p), a=vec3(abs(h.x),h.yz);
  brillo=.06; felpa=1.;
  float enCab = elip(h,RC*1.12) < elip(p-vec3(0.,.62,0.),vec3(.45,.50,.40)) ? 1. : 0.;
  for(int i=0;i<2;i++) if(min(cap(p,uCodo[i],uMano[i],.12,.115),length(p-uMano[i])-.135)<.02) enCab=0.; // las manos no llevan pintura de la cara
  if(id<1.5){
    vec3 c = PELO;
    c = mix(c, CLARO, (1.-enCab)*step(.1,p.z)*smoothstep(.02,-.02,elip(vec3(p.x,p.y-.56,0.),vec3(.29,.34,1.))));
#if PJ!=2
    // Almohadillas de las patas
    for(int i=0;i<2;i++){ vec3 f=p-uPie[i]-vec3(0.,.02,.3); c=mix(c,CLARO,smoothstep(.01,-.01,length(f.xy)-.085)*step(-.03,f.z)*(1.-enCab)); }
#endif
#if PJ==0
    c = mix(c, hex(0xE9A98A), enCab*smoothstep(.01,-.01,length(a.xy-vec2(.39,.405))-.105)*step(-.03,h.z));
#elif PJ==1
    c = mix(c, hex(0xF2AE92), enCab*smoothstep(.01,-.01,length(a.xy-vec2(.55,0.))-.115)*step(-.04,h.z)*step(.46,a.x));
    float m = min(length(a.xy-vec2(.15,.06))-.20, elip(vec3(h.x,h.y+.16,0.),vec3(.33,.25,1.)));
    c = mix(c, CLARO, enCab*step(.05,h.z)*smoothstep(.012,-.012,m));
    if(enCab>.5&&h.z>.1){
      c = mix(c, hex(0x5A2E1C), linea(length((a.xy-vec2(.04,-.105))*vec2(1.,1.4)),.016));
      c = boca(c,h,-.215,.155,2.2);
    }
#endif
    float mj = length((a.xy-vec2(OJO.x+.13,-.10))*vec2(1.,1.25));
    c = mix(c, hex(0xFF7F72), enCab*step(.1,h.z)*.55*smoothstep(.09,.03,mj));
    return c;
  }
  if(id<2.5) return boca(CLARO,h,-.215,.10,3.);
  if(id<3.5){ brillo=.12; vec3 c=PANO; vec3 t=p*9.; float l=length(fract(vec2(atan(p.x,p.z)*3.2,p.y*6.5+.2))-.5); return mix(c,vec3(1.),.9*smoothstep(.17,.13,l)); }
  if(id<4.5){ brillo=.8; felpa=0.; return hex(0x2A1712); }
  if(id<5.5){
    brillo=1.; felpa=0.; vec2 o=vec2(h.x-sign(h.x)*OJO.x,h.y-OJO.y);
    vec3 c = mix(hex(0x1A0F0C), hex(0x5B3420), smoothstep(-.01,-.075,o.y)*(1.-uParpadeo));
    float ab = 1.-smoothstep(.2,.5,uParpadeo);
    c = mix(c, vec3(1.6), ab*smoothstep(.004,-.004,length(o-vec2(-.022,.034))-.024));
    c = mix(c, vec3(1.2), ab*smoothstep(.004,-.004,length(o-vec2(.024,-.03))-.011));
    return c;
  }
  if(id<6.5){ brillo=.35; felpa=.2; vec3 c=hex(0xFF8A1E);
    c = mix(c, hex(0xB85508), enCab*step(.3,h.z)*step(-.13,h.y)*linea(length((a.xy-vec2(.045,-.045))*vec2(1.,1.3)),.011)); return c; }
  if(id<7.5){ brillo=.2; felpa=0.; return hex(0x9A2A2C); }
  felpa=0.; return PELO*.45;
}

