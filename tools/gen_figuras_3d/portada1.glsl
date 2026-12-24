// Mundo 1: la oruga de colores pasea por el prado.
#define CAM vec3(0.,2.3,9.5)
#define MIRA vec3(0.,1.78,0.)
#define ALTO 5.1
#define TMAX 26.
#define NIEBLA vec3(.70,.90,.97)
//--
float camino(float z){ return .35+.34*(2.-z)+.55*sin(z*.75+.6); }
float suelo(vec3 p){
  float d=length(p-vec3(0.,-32.,0.))-32.;
  d=smin(d,elip(p-vec3(-5.2,-.9,-5.5),vec3(5.,3.1,3.6)),.6);
  return smin(d,elip(p-vec3(5.2,-.9,-6.),vec3(4.8,3.4,3.6)),.6);
}
void flor(inout vec2 r, vec3 p, float s, float col, float n, float fase){
  float b=length(p-vec3(0.,.35,0.)*s)-.75*s; if(b>.3){ une(r,b,0.); return; }
  p/=s; p.x-=.10*p.y*p.y*sin(W+fase);
  float k=.7;
  une(r,cap(p,vec3(0.),vec3(0.,.62,0.),.035,.03)*k*s,H(0x3E9B3A));
  une(r,elipGira(p-vec3(.14,.22,.02),vec3(.17,.05,.09),-.5)*k*s,H(0x4DB848));
  vec3 q=p-vec3(0.,.70,.05); q.yz=rot(.35)*q.yz; vec2 a=polar(q.xy,n);
  une(r,elip(vec3(a,q.z)-vec3(.17,0.,0.),vec3(.145,.10,.05))*k*s,col);
  une(r,(length(q*vec3(1.,1.,1.3)-vec3(0.,0.,.05))-.085)*k*s,col==H(0xFFFFFF)?H(0xFFC928):H(0x6B2A20));
}
void mariposa(inout vec2 r, vec3 p, float fase, float c1, float c2){
  float g=W+fase;
  p-=vec3(.35*sin(g),.16*sin(2.*g+fase),.1*cos(g));
  float b=length(p)-.55; if(b>.25){ une(r,b,0.); return; }
  p.xz=rot(-.5+.3*cos(g))*p.xz; p.xy=rot(.25)*p.xy;
  une(r,cap(p,vec3(0.,-.14,0.),vec3(0.,.13,0.),.03,.04),H(0x4A3560));
  vec3 q=vec3(abs(p.x),p.yz); q.xz=rot(.75*sin(8.*g)-.25)*q.xz;
  une(r,elipGira(q-vec3(.21,.12,0.),vec3(.21,.14,.022),.6)*.6,c1);
  une(r,elipGira(q-vec3(.15,-.12,0.),vec3(.14,.11,.022),-.6)*.6,c2);
}
void nube(inout vec2 r, vec3 p, float s){
  float b=length(p)-1.9*s; if(b>.6){ une(r,b,0.); return; }
  p/=s; float d=elip(p,vec3(1.35,.40,.5));
  d=smin(d,length(p-vec3(-.45,.32,0.))-.52,.18); d=smin(d,length(p-vec3(.28,.45,.0))-.62,.18); d=smin(d,length(p-vec3(.85,.16,0.))-.38,.18);
  une(r,d*s,-2.);
}
vec3 cabezaO(vec3 p){ vec3 h=p-vec3(-1.62,1.22+.05*sin(2.*W),.75); h.xy=rot(.07*sin(W))*h.xy; h.xz=rot(-.12+.10*sin(W))*h.xz; return h; }
vec3 solO(vec3 p){ return p-vec3(3.25,4.15,-3.5); }
vec2 mapa(vec3 p){
  vec2 r=vec2(suelo(p)*.9,-1.);
  // Oruga
  float b=length(p-vec3(-.1,.8,.4))-2.5;
  if(b>.4) une(r,b,0.); else {
    vec3 h=cabezaO(p);
    une(r,elip(h,vec3(.68,.72,.62)),-3.);
    vec3 a=vec3(abs(h.x),h.yz); float v=.06*sin(2.*W+1.);
    une(r,cap(a,vec3(.22,.6,0.),vec3(.34+v,1.02,0.),.045,.04),H(0x8E3FD0)); une(r,length(a-vec3(.35+v,1.08,0.))-.12,H(0xA64DF0));
    for(int i=0;i<4;i++){
      float k=float(i), o=2.*W-k*1.1; vec3 c=vec3(-.78+k*.66,.62+.13*max(0.,sin(o)),.45-k*.16);
      une(r,elip(p-c,vec3(.46-.02*k,.54-.02*k,.50)),i==0?H(0x7CC62E):i==1?H(0x2F9BF2):i==2?H(0xFFC91F):H(0xFF8A24));
      for(int j=0;j<2;j++) une(r,elip(p-vec3(c.x+.07*cos(o)-.04,.10+.12*max(0.,sin(o)),c.z+(j==0?.32:-.2)),vec3(.19,.11,.14)),H(0xE8257F));
    }
  }
  mariposa(r,p-vec3(-2.35,3.0,.2),0.,H(0xB07AF0),H(0xD9A8FF)); mariposa(r,p-vec3(-.35,3.05,-.4),2.1,H(0xFFC62B),H(0xFF9A3D)); mariposa(r,p-vec3(1.5,2.75,.2),4.2,H(0x3FA9F5),H(0x8AD4FF));
  for(int i=0;i<9;i++){
    float k=float(i); vec2 x=i==0?vec2(-3.05,1.3):i==1?vec2(-2.35,2.3):i==2?vec2(-3.5,.5):i==3?vec2(-2.7,3.):i==4?vec2(2.35,1.7):i==5?vec2(2.95,1.2):i==6?vec2(2.05,2.6):i==7?vec2(3.45,.5):vec2(2.6,3.);
    flor(r,p-vec3(x.x,-.02-dot(x,x)/64.,x.y),1.05+.25*azar(k),mod(k,3.)<.5?H(0xF04432):mod(k,3.)<1.5?H(0xFFFFFF):H(0x9A7BFF),mod(k,2.)<.5?5.:7.,k*1.7);
  }
  { vec3 s=solO(p); float bs=length(s)-1.5; if(bs>.4) une(r,bs,0.); else {
    une(r,length(s)-.74,-4.); vec3 q=s; q.xy=rot(W/12.)*q.xy; q.xy=polar(q.xy,12.);
    une(r,cap(q,vec3(.95,0.,0.),vec3(1.16+.05*sin(3.*W),0.,0.),.085,.05),H(0xFFB400)); } }
  nube(r,p-vec3(-3.7+.22*sin(W),4.5,-6.),1.25); nube(r,p-vec3(-.1+.16*sin(W+2.),4.2,-7.),.8); nube(r,p-vec3(4.1+.18*sin(W+4.),3.0,-6.5),1.);
  return r;
}
void pinta(vec3 p, float id, inout vec3 c, inout float br, inout float fe){
  if(id==-1.){
    float m=ruido(p.xz*1.6)*.5+ruido(p.xz*5.)*.25;
    c=mix(hex(0x4FA324),hex(0x78C235),m*1.2); br=.0; fe=.6;
    float an=.95+.10*(p.z+2.)*step(-2.,p.z)+.05*sin(p.z*5.)+.04*sin(p.z*11.), d=abs(p.x-camino(p.z)+1.0)-an*smoothstep(-9.,1.,p.z)-.12;
    vec3 a=mix(hex(0xE3B26C),hex(0xCC9650),smoothstep(.55,.85,ruido(p.xz*vec2(2.,4.)))*.6);
    c=mix(c,hex(0x3F8A20),smoothstep(.16,.04,d)); c=mix(c,a,smoothstep(.04,-.02,d));
  }
  if(id==-2.){ c=vec3(1.); br=0.; fe=.3; }
  if(id==-3.){ c=hex(0xF6BE92); br=.25; cara(cabezaO(p),.68,parpadea(.42)*parpadea(.8),.75+.25*sin(2.*W),c,br); }
  if(id==-4.){ c=hex(0xFFCB1E)*1.15; cara(solO(p),.74,.12,.55,c,br); }
}
vec3 fondo(vec2 uv, vec3 rd){ return mix(hex(0xC9F0FB),hex(0x3DB4F2),smoothstep(-.05,.5,uv.y)); }
