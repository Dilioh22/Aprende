// Mundo 2: el pajarito vuela sobre el bosque de otoño.
#define CAM vec3(0.,2.9,9.5)
#define MIRA vec3(0.,2.0,0.)
#define ALTO 5.1
#define TMAX 28.
#define NIEBLA vec3(.42,.74,.76)
//--
vec3 gP; // punto que se está midiendo
float camino(float z){ return .2-.42*z+.75*sin(z*.7+.4); }
float suelo(vec3 p){
  float d=length(p-vec3(0.,-32.,0.))-32.;
  d=smin(d,elip(p-vec3(-4.6,-1.,-4.5),vec3(4.4,2.6,3.2)),.5);
  d=smin(d,elip(p-vec3(4.4,-1.,-5.),vec3(3.8,3.1,3.2)),.5);
  return smin(d,elip(p-vec3(.6,-1.,-8.5),vec3(4.2,4.0,3.)),.5);
}
void pino(inout vec2 r, vec3 p, float s, float col, float fase){
  float b=cap(p,vec3(0.,.3,0.)*s,vec3(0.,1.7,0.)*s,.6*s,.3*s); if(b>.3){ une(r,b,0.); return; }
  p/=s; p.x-=.02*p.y*p.y*sin(W+fase);
  une(r,cil(p-vec3(0.,.12,0.),.09,.2,.02)*s,H(0x7A4A28));
  float o=.03*sin(atan(p.z,p.x)*8.);
  float d=cono(p-vec3(0.,.62,0.),.32,.55+o,.12,.05);
  d=min(d,cono(p-vec3(0.,1.07,0.),.29,.44+o,.08,.05)); d=min(d,cono(p-vec3(0.,1.48,0.),.28,.32+o,.0,.05));
  une(r,d*.8*s,col);
}
void hoja(inout vec2 r, float i){
  float v=mod(i,2.)+1., k=fract(uT*v+azar(i)); // baja una o dos veces por ciclo
  vec3 c=vec3(-3.7+7.4*azar(i+20.)+.45*sin(W*v+i*2.),5.-5.2*k,-1.5+3.6*azar(i+40.));
  vec3 p=gP-c; float b=length(p)-.25; if(b>.15){ une(r,b,0.); return; }
  p.xy=rot(W*v+i)*p.xy; p.yz=rot(W+i*1.7)*p.yz;
  float a=atan(p.y,p.x), R=.115+.045*cos(5.*a);
  une(r,max(length(p.xy)-R,abs(p.z)-.012)*.55-.008,mod(i,3.)<.5?H(0xE8452A):mod(i,3.)<1.5?H(0xFFA51F):H(0xF2701D));
}
void nube(inout vec2 r, vec3 p, float s){
  float b=length(p)-1.9*s; if(b>.6){ une(r,b,0.); return; }
  p/=s; float d=elip(p,vec3(1.35,.40,.5));
  d=smin(d,length(p-vec3(-.45,.32,0.))-.52,.18); d=smin(d,length(p-vec3(.28,.45,.0))-.62,.18); d=smin(d,length(p-vec3(.85,.16,0.))-.38,.18);
  une(r,d*s,-2.);
}
vec3 aveO(vec3 p){ p-=vec3(.75+.18*sin(W),3.05+.16*sin(2.*W+.6),1.2); p.xy=rot(.10+.05*sin(W))*p.xy; p.xz=rot(-.25)*p.xz; return p; }
void ave(inout vec2 r, vec3 q){
  vec3 p=aveO(q); float b=length(p)-1.95; if(b>.4){ une(r,b,0.); return; }
  float al=.62+.55*sin(3.*W);
  float d=elipGira(p-vec3(.12,-.38,-.1),vec3(.50,.42,.42),.35);
  une(r,d,-3.);
  vec3 h=p-vec3(-.22,.12,.10); une(r,elip(h,vec3(.50,.47,.46)),-4.);
  une(r,cap(h,vec3(.02,.42,0.),vec3(.12,.60,-.02),.07,.02),H(0x8A4B22)); une(r,cap(h,vec3(-.08,.42,0.),vec3(-.05,.57,0.),.06,.02),H(0x8A4B22));
  une(r,elip(h-vec3(0.,-.04,.46),vec3(.115,.075,.15)),H(0xFFA51F)); une(r,elip(h-vec3(0.,-.115,.42),vec3(.08,.045,.11)),H(0xF08A10));
  vec3 a=vec3(abs(p.x-.08),p.y+.28,p.z+.18); a.x-=.32; a.xy=rot(-.22-al)*a.xy;
  float w=elip(a-vec3(.50,0.,0.),vec3(.58,.10,.30));
  for(int i=0;i<4;i++){ float k=float(i); vec3 e=a-vec3(.72+.13*k,.0,.20-.16*k); e.xz=rot(-.9+.35*k)*e.xz; w=smin(w,elip(e,vec3(.34,.06,.10)),.05); }
  une(r,w*.8,-5.);
  for(int i=0;i<3;i++){ vec3 e=p-vec3(.55,-.62,-.25); e.xy=rot(-.6)*e.xy; e.xz=rot(.45*float(i-1))*e.xz; une(r,elip(e-vec3(.18,0.,0.),vec3(.32,.06,.11))*.9,i==1?H(0xF0D9B0):H(0x7A421E)); }
  vec3 f=vec3(abs(p.x-.12)-.14,p.y+.80,p.z-.12); une(r,elip(f,vec3(.09,.07,.11)),H(0xFFA51F));
}
vec2 mapa(vec3 p){
  gP=p; vec2 r=vec2(suelo(p)*.9,-1.);
  for(int i=0;i<13;i++){
    float k=float(i);
    vec3 x=i==0?vec3(-2.95,0.,1.):i==1?vec3(-2.1,0.,.2):i==2?vec3(-3.5,.5,-.8):i==3?vec3(-1.55,.0,-1.):i==4?vec3(2.35,0.,1.):i==5?vec3(3.2,0.,.4):i==6?vec3(2.0,.1,-1.):i==7?vec3(3.6,.9,-2.2)
      :i==8?vec3(-3.3,1.15,-3.):i==9?vec3(-2.2,.9,-3.):i==10?vec3(2.6,1.2,-3.4):i==11?vec3(-.5,1.5,-6.6):vec3(1.9,1.7,-6.4);
    pino(r,p-x+vec3(0.,.08,0.),i<8?.95+.3*azar(k):.75+.2*azar(k),mod(k,3.)<.5?H(0x1F7A5C):mod(k,3.)<1.5?H(0x2B8F63):H(0x176350),k);
  }
  for(int i=0;i<6;i++){ float k=float(i); vec3 x=vec3(k<3.?-1.2-1.0*k:.9+1.1*(k-3.),-.08,3.2-.3*mod(k,2.)); // matas y piedras
    une(r,elip(p-x,vec3(.17,.10,.13)),H(0x8C7B74)); }
  for(int i=0;i<4;i++){ vec3 x=vec3(i<2?-2.9+.55*float(i):2.4+.55*float(i-2),0.,2.6-.2*float(i%2)); vec3 q=p-x; float b=length(q)-.6; if(b>.3) une(r,b,0.); else {
    float d=length(q-vec3(0.,.1,0.))-.26; d=smin(d,length(q-vec3(.22,.05,.05))-.2,.08); d=smin(d,length(q-vec3(-.2,.05,.05))-.2,.08); une(r,d,H(0x1C6B52));
    for(int j=0;j<4;j++) une(r,length(q-vec3(-.22+.15*float(j),.2+.08*sin(float(j)*2.),.23))-.05,H(0xE5322D)); } }
  ave(r,p);
  for(int i=0;i<11;i++) hoja(r,float(i));
  nube(r,p-vec3(-4.4+.22*sin(W),5.3,-7.),1.1); nube(r,p-vec3(5.2+.2*sin(W+2.),4.5,-7.),1.); nube(r,p-vec3(-1.3+.16*sin(W+4.),4.7,-9.),.7);
  return r;
}
void pinta(vec3 p, float id, inout vec3 c, inout float br, inout float fe){
  if(id==-1.){
    float m=ruido(p.xz*1.3)*.6+ruido(p.xz*5.)*.3;
    c=mix(hex(0xC95F12),hex(0xF0932A),m); br=0.; fe=.6;
    float d=abs(p.x-camino(p.z))-.62*smoothstep(-13.,2.,p.z)-.14+.04*sin(p.z*6.);
    c=mix(c,hex(0xA64A0E),smoothstep(.13,.04,d)); c=mix(c,mix(hex(0xD9A75E),hex(0xBE8442),smoothstep(.5,.85,ruido(p.xz*vec2(2.,4.)))),smoothstep(.04,-.02,d));
  }
  if(id==-2.){ c=hex(0xFFF3DC); br=0.; fe=.3; }
  if(id==-3.){ vec3 q=aveO(p); c=mix(hex(0x8A4B22),hex(0xF0D3A2),smoothstep(.02,.10,q.z-.05-.5*abs(q.x-.05))); c*=1.-.12*step(.5,fract(q.y*7.+.25*sin(q.x*24.)))*step(.1,q.z); br=.05; fe=.8; }
  if(id==-4.){ vec3 h=aveO(p)-vec3(-.22,.12,.10); c=hex(0x8A4B22); br=.05; fe=.8;
    c=mix(c,hex(0xF3D9AE),smoothstep(.03,-.03,length((vec2(abs(h.x),h.y)-vec2(.155,.04))/vec2(.17,.21))-1.)*step(0.,h.z)); cara(h,.50,parpadea(.3)*parpadea(.77),0.,c,br); }
  if(id==-5.){ vec3 a=aveO(p); float x=abs(a.x-.08); c=mix(hex(0x8A4B22),hex(0x5E2F14),smoothstep(.75,1.05,x)); c=mix(c,hex(0xB56A34),.7*linea(abs(fract(x*5.)-.5),.10)*step(.45,x)); br=.05; fe=.7; }
}
vec3 fondo(vec2 uv, vec3 rd){
  vec3 c=mix(hex(0xA8E0D8),hex(0x1B8FA3),smoothstep(-.05,.5,uv.y));
  float m=.06+.07*sin(uv.x*5.+1.)+.05*sin(uv.x*11.); c=mix(c,hex(0x4E9DA3),smoothstep(.006,-.006,uv.y-m-.03)*.8);
  return c;
}
