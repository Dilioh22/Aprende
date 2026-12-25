// Lo que se cuenta en Matemáticas: figuras y objetos sin fondo. Cada uno es
// una hoja de 4x3 cuadros. Usan los atajos de piezas.glsl y las medidas de
// palabras.js: [medidas de `r`, colores propios (opcional), funciones (opcional)].
const MECE = 'p.y-=1.05;GY(p,.42*A1) GZ(p,.05*A2)';
const CARA = (s, c, y = 0) => `if(id==-1.){c=hex(${c});br=.6;vec3 h=gP-V(0.,${y.toFixed(3)},0.);cara(h,${s.toFixed(3)},1.,.8,c,br);}`;
export const OBJETOS = {
  circulo: [`${MECE} gP=p;U(ext(length(p.xy)-.92,p.z,.24,.13),-1)`, CARA(.62, '0x2F8FF2')],
  cuadrado: [`${MECE} gP=p;U(ext(cj2(p.xy,vec2(.84),.16),p.z,.24,.13),-1)`, CARA(.60, '0xE8362C')],
  triangulo: [`${MECE} gP=p;vec2 q=vec2(abs(p.x),p.y+.12);U(ext(max(dot(q,vec2(.866,.5))-.42,-q.y-.42)-.16+.0*q.x,p.z,.24,.13)*.9,-1)`, CARA(.50, '0x35B34A', -.16)],
  rectangulo: [`${MECE} gP=p;U(ext(cj2(p.xy,vec2(1.10,.62),.14),p.z,.24,.13),-1)`, CARA(.52, '0xFF8A24')],
  estrella: [`${MECE} gP=p;U(estrella(p,1.12)*.9,-1)`, CARA(.46, '0xFFC22E', -.02)],
  corazon: [`${MECE} gP=p;U(corazon(p-V(0.,.05,0.),1.42)*.7,-1)`, CARA(.52, '0xF0407A', .08)],
  manzana: 'p.y-=.88;GY(p,.35*A1) float a=length(p.xz);float d=length(vec2(a-.34,p.y*.86+.04*a))-.60+.10*smoothstep(.1,-.8,p.y);U(smin(d,length(p)-.72,.14)*.85,0xE02B34) U(cap(p,V(0.,.40,0.),V(.12,1.08,0.),.055,.07),CCAFE) hojaV(r,p-V(.10,.86,0.),.80,.40,float(0x5DBB3A));',
  fresa: ['p.y-=.86;GY(p,.35*A1) gP=p;float k=clamp((p.y+.75)/1.2,0.,1.);U((length(vec2(length(p.xz),max(abs(p.y+.06)-.34,0.)))-mix(.22,.68,sqrt(k)))*.7,-1) for(int i=0;i<7;i++){vec3 q=p-V(0.,.86,0.);GY(q,.8976*float(i)+.3) GZ(q,.42) q/=.62;U(elip(q-V(.5,.06*sin(q.x*3.),0.),V(.52,.07,.22))*.4,0x45A83A)} U(cap(p,V(0.,.8,0.),V(.06,1.18,0.),.065,.055),0x45A83A)',
    'if(id==-1.){c=hex(0xF0304A);br=.7;float a=atan(gP.z,gP.x)*8./PI,y=gP.y*5.;vec2 g=vec2(fract(a+.5*mod(floor(y),2.))-.5,fract(y)-.5);TI(0xFFE08A,length(g*vec2(1.,.62))-.13)}'],
  pelota: ['p.y-=1.0;GZ(p,.35*A1) GY(p,.5*A1+.4) gP=p;U(length(p)-.92,-1)',
    'if(id==-1.){float k=mod(floor((atan(gP.x,gP.z)+PI)/(2.*PI)*6.),3.);c=k<.5?hex(0xF03A35):k<1.5?hex(0xFFFFFF):hex(0x2F8FF2);TI(0xFFC22E,length(gP.xz)-.26) br=.9;}'],
  globo: 'p.x-=.06*A1;p.y-=.05*A2;GZ(p,.07*A1) vec3 q=p-V(0.,1.36,0.);U(elip(q,V(.72,.80+.06*step(0.,-q.y),.70)),0x9B62E8) U(cono(p-V(0.,.49,0.),.07,.13,.05,.02),0x7F46D0) U(cap(p,V(0.,.44,0.),V(.05*A2,.02,0.),.022,.022),CBLANCO)',
  pato: 'GY(p,-.35) vec3 q=p-V(-.08,.62+.03*A2,0.);U(smin(elip(q,V(.82,.56,.58)),cap(q,V(-.55,.12,0.),V(-.92,.46,0.),.24,.07),.2),0xFFCB2E) U(elip(V(q.x+.10,q.y-.06,abs(q.z)-.52),V(.42,.26,.12)),0xF5AE1C) vec3 h=p-V(.42,1.42+.03*A2,.10);GZ(h,.08*A1) U(length(h)-.46,0xFFCB2E) U(elip(h-V(.46,-.08,0.),V(.27,.10,.22)),0xFF8A24) U(length(V(h.x-.27,h.y-.12,abs(h.z)-.31))-.075,CNEGRO)',
  pez: ['p.y-=1.0+.05*A2;p.x-=.10;GY(p,.25*A1-.15) p*=1.16;gP=p;float o=.10*sin(2.*W+2.*p.x);p.z-=o*smoothstep(.2,-1.,p.x);U(elip(p-V(.14,0.,0.),V(.82,.60,.40))*.85,-1) vec3 t=V(p.x+.86,abs(p.y),p.z);U(elipGira(t-V(-.16,.24,0.),V(.36,.19,.09),-.85)*.8,0xFF7A1E) U(elip(p-V(.08,.58,0.),V(.36,.24,.08))*.8,0xFF7A1E) U(length(V(p.x-.58,p.y-.14,abs(p.z)-.27))-.125,CBLANCO) U(length(V(p.x-.63,p.y-.14,abs(p.z)-.34))-.075,CNEGRO)',
    'if(id==-1.){c=hex(0xFF9A2E);br=.7;TI(0xFFFFFF,abs(gP.x-.20)-.09) TI(0xFFFFFF,abs(gP.x+.36)-.07)}'],
  flor: 'p.y-=.02;p.x-=.05*p.y*A1;U(cap(p,V(0.),V(0.,1.1,0.),.075,.065),0x3E9B3A) hojaV(r,p-V(0.,.30,0.),.72,.45,float(0x4DB848));hojaV(r,V(-p.x,p.y-.22,p.z),.66,.55,float(0x4DB848));flor(r,p-V(0.,1.36,.05),.80,0xF77FB0,0xFFC22E);',
  carro: 'p.y-=.42;GY(p,-.35+.18*A1) p*=1.2;carro(r,p,0xE8362C);',
};
