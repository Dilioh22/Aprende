// Piezas y atajos para los dibujos de palabras.
#define U(d,c) une(r,d,float(c));
#define V vec3
#define A1 sin(W)
#define A2 sin(2.*W)
#define GX(q,a) q.yz=rot(a)*q.yz;
#define GY(q,a) q.xz=rot(a)*q.xz;
#define GZ(q,a) q.xy=rot(a)*q.xy;
#define CB(n,h,s,c,b) cabeza(n,h,s,float(c),b)
#define TI(col,d) c=mix(c,hex(col),smoothstep(.008,-.008,d));
#define CPIEL 0xF4B98C
#define CMAD 0xC07A3E
#define CCAFE 0x7A4A28
#define CVERDE 0x4FAE3C
#define CROJO 0xE8362C
#define CAZUL 0x2F8FF2
#define CORO 0xFFC22E
#define CGRIS 0xB4BECB
#define CNEGRO 0x3A3644
#define CBLANCO 0xFFFFFF
#define CROSA 0xF77FB0
vec3 gP;
float ext(float d, float z, float h, float k){ vec2 w=vec2(d,abs(z)-h)+k; return min(max(w.x,w.y),0.)+length(max(w,0.))-k; }
float cj2(vec2 p, vec2 b, float k){ vec2 q=abs(p)-b+k; return length(max(q,0.))+min(max(q.x,q.y),0.)-k; }
float sg2(vec2 p, vec2 a, vec2 b){ vec2 u=p-a, v=b-a; return length(u-v*clamp(dot(u,v)/dot(v,v),0.,1.)); }
float est2(vec2 p, float R){ const vec2 a=vec2(.809017,-.587785), b=vec2(-.809017,-.587785); p.x=abs(p.x); p-=2.*max(dot(a,p),0.)*a; p-=2.*max(dot(b,p),0.)*b;
  p.x=abs(p.x); p.y-=R; vec2 g=.48*vec2(.587785,.809017)-vec2(0.,1.); float h=clamp(dot(p,g)/dot(g,g),0.,R); return length(p-g*h)*sign(p.y*g.x-p.x*g.y); }
float estrella(vec3 p, float s){ return ext(est2(p.xy,s*.9),p.z,s*.18,s*.12)-.07*s; }
/// Semiesfera o tapa: solo la parte de arriba de `y`.
float sobre(float d, float y){ return max(d,-y); }
void arbol(inout vec2 r, vec3 p, float s, int col){ p/=s; vec2 q=vec2(1e3,0.); p.x-=.05*p.y*A1;
  une(q,cap(p,V(0.),V(0.,.75,0.),.14,.10),float(0x8A5A34));
  float d=length(p-V(0.,1.25,0.))-.42; d=smin(d,length(p-V(-.34,1.02,.05))-.33,.1); d=smin(d,length(p-V(.35,1.04,.05))-.33,.1);
  une(q,(d+.02*sin(p.x*14.)*sin(p.y*14.)*sin(p.z*14.))*.85,float(col)); if(q.x*s<r.x) r=vec2(q.x*s,q.y); }
void pinito(inout vec2 r, vec3 p, float s){ p/=s; vec2 q=vec2(1e3,0.); p.x-=.04*p.y*A1;
  une(q,cil(p-V(0.,.15,0.),.12,.2,.03),float(0x8A5A34)); float a=atan(p.z,p.x), o=.03*sin(a*9.);
  une(q,(cono(p-V(0.,.62,0.),.32,.66,.16,.04)+o)*.75,float(0x2F8F45)); une(q,(cono(p-V(0.,1.06,0.),.30,.52,.12,.04)+o)*.75,float(0x389E4C)); une(q,(cono(p-V(0.,1.48,0.),.30,.38,.02,.04)+o)*.75,float(0x43AE55));
  if(q.x*s<r.x) r=vec2(q.x*s,q.y); }
/// Flor de frente (eje z).
void flor(inout vec2 r, vec3 p, float s, int col, int cen){ vec2 k=polar(p.xy,6.); une(r,elip(V(k.x-.58*s,k.y,p.z-.12*k.x),V(.42,.29,.12)*s)*.85,float(col)); une(r,elip(p-V(0.,0.,.06*s),V(.30,.30,.17)*s),float(cen)); }
float nubeD(vec3 p, float s){ p/=s; float d=length(p-V(0.,.12,0.))-.42; d=smin(d,length(p-V(-.45,-.05,.03))-.30,.12); d=smin(d,length(p-V(.46,-.04,.03))-.32,.12); d=smin(d,length(p-V(.22,.22,0.))-.32,.1); return max(d,-p.y-.27)*s*.9; }
/// Vapor que sube y se deshace, en ciclo.
void vapor(inout vec2 r, vec3 p, float s, int col){ for(int i=0;i<5;i++){ float k=float(i), f=fract(uT+k/5.); une(r,length(p-V(.20*sin(5.*f+k*2.),1.1*f,.05*sin(k))*s)-.20*s*sin(PI*sqrt(f)),float(col)); } }
float mar(vec3 p, float R){ return (cil(p-V(0.,.06,0.),R,.09,.05)+.022*sin(p.x*9.-2.*W)*sin(p.z*7.+1.))*.7; }
void rueda(inout vec2 r, vec3 p, float R, float g){ p=p.xzy; une(r,cil(p,R,g,.04),float(CNEGRO)); une(r,cil(p,R*.55,g+.02,.02),float(0xD9E0E8)); }
void carro(inout vec2 r, vec3 p, int col){ vec3 a=V(p.xy,abs(p.z)); p.y-=.02*sin(6.*W);
  une(r,caja(p-V(0.,.55,0.),V(1.12,.27,.50),.2),float(col)); une(r,smin(caja(p-V(-.06,.98,0.),V(.60,.30,.42),.18),1e2,.1),float(col));
  une(r,caja(p-V(-.06,1.0,0.),V(.52,.19,.45),.10),float(0xA8DDF5)); une(r,caja(p-V(-.06,1.0,0.),V(.64,.18,.35),.08),float(0xA8DDF5)); une(r,caja(p-V(-.06,1.0,0.),V(.045,.24,.47),.03),float(col));
  une(r,length(a-V(1.08,.60,.30))-.11,float(0xFFF0A8)); une(r,caja(p-V(0.,.36,0.),V(1.18,.07,.46),.06),float(0xD9E0E8));
  a.x=abs(a.x)-.64; a.y-=.27; a.z-=.44; rueda(r,a,.27,.10); }
void casita(inout vec2 r, vec3 p, float s, int pared, int techo){ p/=s; vec2 q=vec2(1e3,0.);
  une(q,caja(p-V(0.,.40,0.),V(.52,.40,.42),.03),float(pared)); vec3 t=p-V(0.,.80,0.); une(q,max(max(dot(vec2(abs(t.x),t.y),vec2(.64,.77))-.42,-t.y),abs(t.z)-.52)*.95,float(techo));
  une(q,caja(p-V(0.,.24,.42),V(.12,.24,.04),.03),float(0x8A4A22)); une(q,caja(V(abs(p.x)-.32,p.y-.45,p.z-.42),V(.09,.10,.03),.02),float(0x4FA8E8)); if(q.x*s<r.x) r=vec2(q.x*s,q.y); }
void velero(inout vec2 r, vec3 p, int casco, int v1, int v2){ p.y-=.10+.05*A2; GZ(p,.07*A1)
  float d=elip(p-V(0.,.42,0.),V(1.0,.40,.36)); une(r,max(d,p.y-.40)*.8,float(casco)); une(r,max(elip(p-V(0.,.42,0.),V(1.03,.42,.38)),abs(p.y-.36)-.045)*.8,float(CBLANCO));
  une(r,cap(p,V(0.,.35,0.),V(0.,2.05,0.),.035,.03),float(CMAD)); float b=.12*sin(p.y*2.4);
  une(r,ext(max(dot(p.xy-V(.08,.60,0.).xy,vec2(.80,.60))-.72,max(-p.x+.07,-p.y+.58)),p.z-b,.03,.02)*.8,float(v1));
  une(r,ext(max(dot(vec2(-p.x-.08,p.y-.60),vec2(.88,.48))-.55,max(p.x+.07,-p.y+.58)),p.z-b,.03,.02)*.8,float(v2));
  une(r,ext(max(abs(p.y-1.96)-.09+.25*p.x,-p.x),p.z-.05*sin(p.x*12.-3.*W),.02,.01)*.7+max(p.x-.34,0.),float(CROJO)); }
/// Animal sentado: devuelve el punto desde el centro de su cabeza.
vec3 sentado(inout vec2 r, vec3 p, int a, int b){ float s=.02*A2; vec3 q=V(abs(p.x),p.yz);
  une(r,elip(p-V(0.,.58,-.08),V(.46,.56+s,.44)),float(a)); une(r,elip(p-V(0.,.56,.14),V(.30,.42,.28)),float(b));
  une(r,cap(q,V(.22,.72,.22),V(.20,.14,.42),.14,.13),float(a)); une(r,elip(q-V(.20,.09,.50),V(.16,.10,.17)),float(b)); une(r,elip(q-V(.44,.24,.02),V(.22,.24,.34)),float(a));
  vec3 h=p-V(0.,1.42+s,.10); GZ(h,.09*A1) une(r,elip(h,V(.54,.48,.46)),CB(0,h,.54,a,0.)); return h; }
void hocico(inout vec2 r, vec3 h, int b){ une(r,elip(V(abs(h.x)-.10,h.y+.17,h.z-.42),V(.16,.13,.12)),float(b)); une(r,elip(h-V(0.,-.075,.52),V(.085,.055,.05)),float(0x4A2A22)); }
/// Animal de cuatro patas mirando a la derecha; devuelve lo mismo.
vec3 cuadru(inout vec2 r, vec3 p, int a, int pat){ float s=.02*A2; vec3 q=V(abs(p.x+.18)-.42,p.y,abs(p.z)-.17);
  une(r,min(cap(q,V(0.,.72,0.),V(0.,.12,0.),.13,.10),1e3),float(a)); une(r,cil(q-V(0.,.07,0.),.12,.08,.03),float(pat));
  float d=elip(p-V(-.18,.92+s,0.),V(.72,.38,.34)); d=smin(d,cap(p,V(.32,1.0,0.),V(.58,1.45+s,.10),.24,.20),.15); une(r,d,float(a));
  vec3 h=p-V(.62,1.62+s,.18); GZ(h,.08*A1) GY(h,-.25) une(r,elip(h,V(.38,.40,.36)),CB(0,h,.40,a,0.)); une(r,elip(h-V(0.,-.22,.20),V(.25,.18,.22)),float(pat)); une(r,length(V(abs(h.x)-.09,h.y+.20,h.z-.41))-.028,float(CNEGRO)); return h; }
/// Ave de frente con alas que aletean.
vec3 ave(inout vec2 r, vec3 p, int a, int b, int pico, float vuelo){ vec3 q=V(abs(p.x),p.yz);
  une(r,elip(p-V(0.,.72,0.),V(.46,.52,.44)),float(a)); une(r,elip(p-V(0.,.66,.14),V(.34,.40,.34)),float(b)); une(r,cap(q,V(.16,.28,.05),V(.16,.06,.05),.045,.045),float(pico)); une(r,elip(q-V(.17,.05,.14),V(.11,.05,.16)),float(pico));
  vec3 w=q-V(.40,.86,-.02); GZ(w,-1.05+vuelo) une(r,elip(w-V(.36,0.,0.),V(.44,.20,.10)),float(a));
  vec3 h=p-V(0.,1.42,.06); GZ(h,.08*A1) une(r,elip(h,V(.42,.40,.39)),CB(0,h,.42,a,0.)); une(r,elip(h-V(0.,-.10,.42),V(.11,.09,.17)),float(pico)); return h; }
/// Contorno de una camisa: ancho, alto y hasta dónde baja la manga.
float camisa(vec2 q, float w, float h, float m){ vec2 a=vec2(abs(q.x),q.y); float d=cj2(q-vec2(0.,-.08),vec2(w+.10*(.2-q.y),h),.1); d=smin(d,sg2(a,vec2(w-.08,h-.26),vec2(w+.34*(m>.5?.75:1.),h-.58-m*.55))-.17,.05); return max(d,-(length(q-vec2(0.,h))-.22)); }
