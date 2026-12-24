// Piezas para las portadas y los dibujos de palabras. El "id" de cada pieza
// es su color 0xRRGGBB; los negativos los pinta la función `pinta` de la escena.
uniform float uT; // 0 a 1: una vuelta completa del ciclo
#define W (6.2831853*uT)
#define H(c) float(c)
#ifndef CAM
#define CAM vec3(0.,1.75,9.)
#endif
#ifndef MIRA
#define MIRA vec3(0.,1.05,0.)
#endif
#ifndef ALTO
#define ALTO 2.75
#endif
#ifndef TMAX
#define TMAX 14.
#endif
float caja(vec3 p, vec3 b, float r){ vec3 q=abs(p)-b+r; return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r; }
float cil(vec3 p, float r, float h, float k){ vec2 d=vec2(length(p.xz)-r,abs(p.y)-h)+k; return min(max(d.x,d.y),0.)+length(max(d,0.))-k; }
/// Cono de radio `a` abajo y `b` arriba, con media altura `h`.
float cono(vec3 p, float h, float a, float b, float k){
  vec2 q=vec2(length(p.xz),p.y), k1=vec2(b,h), k2=vec2(b-a,2.*h);
  vec2 ca=vec2(q.x-min(q.x,q.y<0.?a:b),abs(q.y)-h), cb=q-k1+k2*clamp(dot(k1-q,k2)/dot(k2,k2),0.,1.);
  return (cb.x<0.&&ca.y<0.?-1.:1.)*sqrt(min(dot(ca,ca),dot(cb,cb)))-k;
}
vec2 polar(vec2 p, float n){ float s=2.*PI/n, a=atan(p.y,p.x); a=mod(a+s*.5,s)-s*.5; return length(p)*vec2(cos(a),sin(a)); }
float azar(float n){ return fract(sin(n*127.1)*43758.5453); }
float ruido(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
  #define R(a,b) fract(sin(dot(i+vec2(a,b),vec2(127.1,311.7)))*43758.5453)
  return mix(mix(R(0,0),R(1,0),f.x),mix(R(0,1),R(1,1),f.x),f.y); }
float corazon(vec3 p, float s){ p/=s; p.x=abs(p.x); p.z*=1.5; p.y=p.y*1.05-p.x*sqrt(max(1.-p.x*.62,0.))*.62+.12; return (length(p)-.62)*.5*s; }
float parpadea(float en){ float d=(uT-en)/.028; return 1.-exp(-d*d); }
/// Cara pintada: `h` es el punto desde el centro de la cabeza y `s` su radio.
void cara(vec3 h, float s, float ab, float boca, inout vec3 c, inout float br){
  if(h.z<0.) return;
  vec2 q=h.xy/s, a=vec2(abs(q.x),q.y);
  c=mix(c,hex(0xFF6F7D),.62*smoothstep(.17,.09,length((a-vec2(.54,-.17))*vec2(1.,1.35))));
  float m=smoothstep(1.07,.93,length((a-vec2(.31,.10))/vec2(.135,.20*ab+.014)));
  c=mix(c,hex(0x2A1B1B),m); br=mix(br,1.,m);
  vec2 b=vec2(q.x-sign(q.x)*.31,q.y-.10);
  c=mix(c,vec3(1.),step(.6,ab)*max(smoothstep(.062,.045,length(b-vec2(-.035,.08))),smoothstep(.034,.02,length(b-vec2(.05,-.08)))));
  vec2 k=q-vec2(0.,-.17);
  if(boca>.05){
    float d=max(length(k/vec2(.20,.27*boca+.03))-1.,k.y*6.);
    c=mix(c,hex(0x8E2033),smoothstep(.05,-.05,d));
    c=mix(c,hex(0xFF7F8C),smoothstep(.05,-.05,max(d+.08,length((k+vec2(0.,.30*boca))/vec2(.14,.13))-1.)));
  } else c=mix(c,hex(0x5A2424),linea(abs(k.y+.09-k.x*k.x*2.2)+step(.19,abs(k.x)),.022));
}
/// Elipsoide girado `a` radianes en el plano XY.
float elipGira(vec3 p, vec3 r, float a){ p.xy=rot(a)*p.xy; return elip(p,r); }
/// Cabezas con cara de la escena: `cabeza` anota dónde están al medir y
/// `pintaCabeza` les dibuja la cara. Su id es -20 menos el número.
vec3 gC[3]; float gS[3], gCol[3], gBoca[3];
float cabeza(int i, vec3 h, float s, float col, float boca){ gC[i]=h; gS[i]=s; gCol[i]=col; gBoca[i]=boca; return -20.-float(i); }
void pintaCabeza(float id, inout vec3 c, inout float br){
  if(id>-20.||id<-22.) return;
  int i=int(-id-20.+.5); c=hex(int(gCol[i])); br=.25;
  cara(gC[i],gS[i],parpadea(.35+.13*float(i))*parpadea(.82-.09*float(i)),gBoca[i],c,br);
}
float gemaS(vec3 p, float s){ p/=s; vec2 q=polar(p.xz,8.); return max(p.y-.34,max(dot(vec2(q.x,p.y),vec2(.644,.765))-.644,dot(vec2(q.x,p.y),vec2(.724,-.69))-.724))*s; }
void hojaV(inout vec2 r, vec3 p, float s, float a, float col){ p.xy=rot(a)*p.xy; p/=s; p.z-=.25*p.x*p.x; une(r,max(elip(p-vec3(.5,0.,0.),vec3(.5,.24*(1.-.35*p.x),.05))*.6,length(p-vec3(.5,0.,0.))-.62)*s,col); }
/// Muñeco de pie en el origen, de alto 1.65*e. `mi` y `md` son sus manos.
void persona(inout vec2 r, vec3 p, float e, int n, float ropa, float pelo, float piernas, float falda, vec3 mi, vec3 md, float giro){
  p/=e; vec2 q=vec2(1e3,0.); const float PIEL=float(0xF4B98C);
  vec3 a=vec3(abs(p.x),p.yz);
  une(q,cap(a,vec3(.12,.46,0.),vec3(.13,.10,0.),.09,.085),piernas); une(q,elip(a-vec3(.14,.06,.05),vec3(.10,.07,.15)),float(0x6B4430));
  if(falda>.5) une(q,cono(p-vec3(0.,.55,0.),.27,.36,.15,.05),ropa);
  une(q,cap(p,vec3(0.,.55,0.),vec3(0.,.84,0.),.21,.17),ropa);
  une(q,cap(p,vec3(-.19,.86,0.),mix(vec3(-.19,.86,0.),mi,.88),.075,.07),ropa); une(q,cap(p,vec3(.19,.86,0.),mix(vec3(.19,.86,0.),md,.88),.075,.07),ropa);
  une(q,min(length(p-mi),length(p-md))-.088,PIEL);
  vec3 h=p-vec3(0.,1.28,0.); h.xy=rot(giro)*h.xy;
  une(q,elip(h,vec3(.36,.35,.34)),cabeza(n,h,.36,PIEL,.75));
  une(q,length(vec3(abs(h.x)-.36,h.y+.02,h.z))-.06,PIEL);
  une(q,max(elip(h-vec3(0.,.04,-.045),vec3(.40,.39,.385)),-elip(h-vec3(0.,-.13,.33),vec3(.335,.33,.40)))*.85,pelo);
  if(q.x*e<r.x) r=vec2(q.x*e,q.y);
}
