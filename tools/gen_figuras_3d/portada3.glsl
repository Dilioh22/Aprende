// Mundo 3: el castillo, con globos, arcoíris y estrellas.
#define CAM vec3(0.,2.6,9.5)
#define MIRA vec3(0.,2.05,0.)
#define ALTO 5.4
#define TMAX 26.
//--
float camino(float z){ return .30*sin((z+.2)*1.1)*smoothstep(-.4,1.5,z); }
float suelo(vec3 p){ return elip(p-vec3(0.,-3.9,-.6),vec3(7.5,4.6,5.2)); }
void torre(inout vec2 r, vec3 p, float R, float h, float col, float band, float fase){
  float b=cap(p,vec3(0.),vec3(0.,h+1.5,0.),R*1.6,R*1.4); if(b>.35){ une(r,b,0.); return; }
  float d=cil(p-vec3(0.,h*.5,0.),R,h*.5,.03);
  vec3 q=p-vec3(0.,h,0.); d=min(d,cil(q,R*1.17,.09,.03));
  une(r,d,-1.);
  une(r,cil(q-vec3(0.,.12,0.),R*1.34,.035,.03),H(0xFFB51F));
  une(r,cono(q-vec3(0.,.12+R*1.25,0.),R*1.25,R*1.28,0.,.02)*.8,-10.-col);
  float y=.12+R*2.5; une(r,cap(q,vec3(0.,y-.05,0.),vec3(0.,y+.34,0.),.02,.02),H(0xFFB51F)); une(r,length(q-vec3(0.,y+.36,0.))-.045,H(0xFFD24A));
  vec3 f=q-vec3(.17,y+.22,.05*sin(9.*(q.x)-2.*W+fase)); une(r,caja(f,vec3(.16,.09-.25*max(0.,f.x)*0.,.012),.01)*.6,band);
  // Ventana
  vec3 w=p-vec3(0.,h*.72,R); float v=min(caja(w,vec3(.07,.10,.05),.01),max(length(w.xy-vec2(0.,.10))-.07,abs(w.z)-.05));
  une(r,v-.035,H(0xFFB51F)); une(r,v-.008-.0*w.z+(-.03)*step(0.,w.z)*0.,-4.); une(r,min(caja(w-vec3(0.,0.,.03),vec3(.07,.10,.06),.01),max(length(w.xy-vec2(0.,.10))-.07,abs(w.z-.03)-.06)),-4.);
}
void globos(inout vec2 r, vec3 p, float fase){
  p-=vec3(.10*sin(W+fase),.12*sin(W+fase+1.),0.); p.xy=rot(.06*sin(W+fase))*p.xy;
  float b=length(p-vec3(0.,.1,0.))-1.1; if(b>.3){ une(r,b,0.); return; }
  for(int i=0;i<4;i++){ vec3 c=i==0?vec3(-.30,.45,0.):i==1?vec3(.02,.72,-.1):i==2?vec3(.32,.42,-.05):vec3(.02,.36,.2);
    une(r,elip(p-c,vec3(.23,.28,.23)),i==0?H(0x33BDF2):i==1?H(0xF23B4E):i==2?H(0x9BD630):H(0xFFC928));
    une(r,cap(p,c-vec3(0.,.28,0.),vec3(0.,-.55,0.),.008,.008),H(0xFFFFFF)); }
  une(r,length(p-vec3(0.,-.55,0.))-.04,H(0xF58AC0));
}
void nube(inout vec2 r, vec3 p, float s){
  float b=length(p)-1.9*s; if(b>.6){ une(r,b,0.); return; }
  p/=s; float d=elip(p,vec3(1.35,.40,.5));
  d=smin(d,length(p-vec3(-.45,.32,0.))-.52,.18); d=smin(d,length(p-vec3(.28,.45,.0))-.62,.18); d=smin(d,length(p-vec3(.85,.16,0.))-.38,.18);
  une(r,d*s,-2.);
}
vec3 aeroO(vec3 p){ return p-vec3(-1.75+.15*sin(W),4.85+.16*sin(W+1.),-3.5); }
vec2 mapa(vec3 p){
  vec2 r=vec2(suelo(p),-3.);
  { float b=length(p-vec3(0.,2.2,-1.2))-3.; if(b>.4) une(r,b,0.); else {
    vec3 s=vec3(abs(p.x),p.yz);
    torre(r,p-vec3(0.,.5,-1.5),.46,2.35,1.,H(0xFF5FB0),0.);
    float z=p.x<0.?1.:0.;
    torre(r,s-vec3(.92,.45,-1.1),.32,1.65,2.+z,p.x<0.?H(0x3A86FF):H(0x7A4DF0),1.); torre(r,s-vec3(1.68,.35,-.8),.32,1.25,1.,H(0xFF5FB0),2.);
    float m=caja(p-vec3(0.,.95,-1.05),vec3(1.55,.55,.22),.03); vec3 a=p-vec3(0.,1.55,-1.05); a.x=mod(a.x+.13,.26)-.13; m=min(m,max(caja(a,vec3(.075,.09,.2),.02),abs(p.x)-1.5));
    m=min(m,caja(p-vec3(0.,1.05,-.92),vec3(.42,.65,.25),.04)); une(r,m,-1.);
    vec3 d=p-vec3(0.,.95,-.68); float u=max(min(caja(d,vec3(.24,.32,.06),.01),max(length(d.xy-vec2(0.,.30))-.24,abs(d.z)-.06)),-1.); une(r,u-.055,H(0xFFB51F)); vec3 e=d-vec3(0.,0.,.05); une(r,min(caja(e,vec3(.24,.32,.06),.01),max(length(e.xy-vec2(0.,.30))-.24,abs(e.z)-.06))-.008,-5.);
    une(r,length(vec3(abs(d.x)-.06,d.y-.02,d.z-.13))-.03,H(0xFFD24A)); une(r,corazon(p-vec3(0.,1.55,-.64),.15),H(0xFF4F9A)); } }
  globos(r,p-vec3(-2.75,3.0,.2),0.); globos(r,p-vec3(2.8,3.05,.2),2.4);
  { vec3 a=aeroO(p); float b=length(a)-.9; if(b>.3) une(r,b,0.); else { une(r,smin(length(a-vec3(0.,.2,0.))-.46,cap(a,vec3(0.),vec3(0.,-.32,0.),.3,.12),.2),-6.); une(r,caja(a-vec3(0.,-.66,0.),vec3(.12,.09,.12),.03),H(0xB5713A)); vec3 q=vec3(abs(a.x),a.y,abs(a.z)); une(r,cap(q,vec3(.10,-.6,.1),vec3(.12,-.34,.1),.01,.01),H(0x7A4A28)); } }
  nube(r,p-vec3(-4.1+.15*sin(W),1.35,-1.8),1.05); nube(r,p-vec3(4.1+.15*sin(W+2.),1.25,-1.8),1.05);
  for(int i=0;i<14;i++){ float k=float(i); vec2 x=vec2((i<7?-1.:1.)*(.95+2.5*azar(k+3.)),.6+2.4*azar(k+31.)); vec3 q=p-vec3(x.x,0.,x.y);
    float b=length(q.xz)-.2; if(b>.25){ une(r,max(b,suelo(p)-.3),0.); continue; }
    q.y=suelo(p)-.10; q.x-=.03*sin(W+k); vec2 a=polar(q.xz,5.); une(r,elip(vec3(a.x-.075,q.y,a.y),vec3(.065,.03,.045))*.7,mod(k,2.)<.5?H(0xFFFFFF):H(0xFFD22E)); une(r,(length(q-vec3(0.,.02,0.))-.045)*.8,H(0xFFA51F)); }
  for(int i=0;i<6;i++){ float k=float(i); vec3 x=vec3((i<3?-1.:1.)*(2.05+.42*mod(k,3.)),.42-.17*mod(k,3.),-.35+.1*mod(k,2.)); une(r,length(p-x)-.30+.02*sin(p.x*22.)*sin(p.y*22.)*sin(p.z*22.),H(0x2E9147)); }
  return r;
}
void pinta(vec3 p, float id, inout vec3 c, inout float br, inout float fe){
  if(id==-1.){ c=hex(0xE9D6BC); br=.1; float f=floor(p.y*6.), x=fract((p.x+.5*mod(f,2.)*.4)*2.5), y=fract(p.y*6.); float s=azar(f*7.+floor((p.x+.5*mod(f,2.)*.4)*2.5)*3.);
    if(s>.62) c=mix(c,hex(0xCDB08E),.6*smoothstep(.06,.12,x)*smoothstep(.94,.88,x)*smoothstep(.1,.2,y)*smoothstep(.9,.8,y)); }
  if(id==-2.){ c=hex(0xFBEFFF); br=0.; fe=.3; }
  if(id==-3.){ c=mix(hex(0x4C9E2C),hex(0x7CC63A),ruido(p.xz*1.5)*.7+ruido(p.xz*6.)*.3); br=0.; fe=.6;
    float d=abs(p.x-camino(p.z))-.30-.16*max(0.,p.z+.4); d=max(d,-(p.z+.9)); c=mix(c,hex(0x3B7F24),smoothstep(.12,.03,d));
    vec2 q=vec2(p.x*2.6,p.z*3.4); q.x+=.5*mod(floor(q.y),2.); vec2 g=fract(q)-.5; float k=length(g*vec2(1.,1.15)); c=mix(c,mix(hex(0xE0BE98),hex(0xC79C78),smoothstep(.44,.38,k)*.8),smoothstep(.03,-.02,d)); }
  if(id==-4.){ c=mix(hex(0xFFB42A),hex(0xFFE27A),.5+.5*sin(W*2.+p.x*4.)); c=mix(c,hex(0xB5651D),linea(abs(fract(p.x*11.+p.y*11.)-.5),.07)*.0); br=.7; }
  if(id==-5.){ c=mix(hex(0xA35A2A),hex(0x7A3E1A),linea(abs(fract(p.x*10.)-.5),.08)); c=mix(c,hex(0x5A2A10),linea(abs(p.x),.012)); br=.2; }
  if(id==-6.){ vec3 a=aeroO(p); float k=mod(floor((atan(a.x,a.z)+PI)/(PI/4.)),4.); c=k<.5?hex(0xF24B4B):k<1.5?hex(0xFFC93A):k<2.5?hex(0x3FA9F5):hex(0xFF8AC4); }
  if(id<=-10.){ float k=-id-10.; c=k<1.5?hex(0xE8318F):k<2.5?hex(0x7A3FE8):hex(0x2F7BEA); float f=p.y*9.; c*=1.-.28*smoothstep(.25,0.,fract(f+.18*abs(sin(p.x*22.+3.14*mod(floor(f),2.)*.5)))); br=.4; }
}
vec3 fondo(vec2 uv, vec3 rd){
  vec3 c=mix(hex(0xFFB3D0),hex(0xB45BE0),smoothstep(-.15,.22,uv.y)); c=mix(c,hex(0x3A1C9C),smoothstep(.12,.52,uv.y));
  float a=(length((uv-vec2(0.,-.22))*vec2(.86,1.))-.40)/.032; // arcoíris
  if(a>0.&&a<6.&&uv.y>-.36){ float k=floor(a); vec3 x=k<.5?hex(0xA66BFF):k<1.5?hex(0x4FA8FF):k<2.5?hex(0x6BD66B):k<3.5?hex(0xFFE45C):k<4.5?hex(0xFFA64D):hex(0xFF6A7A); c=mix(c,x,.82*smoothstep(0.,.15,a)*smoothstep(6.,5.85,a)); }
  for(int i=0;i<34;i++){ float k=float(i); vec2 q=abs(uv-vec2(-.7+1.4*azar(k),.10+.42*azar(k+50.))); float s=(.010+.012*azar(k+9.))*(.65+.35*sin(W*(1.+mod(k,3.))+k*2.));
    c=mix(c,hex(0xFFF6C8),smoothstep(1.,.6,pow(q.x/s,.6)+pow(q.y/s,.6))); }
  return c;
}
