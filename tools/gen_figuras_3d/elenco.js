// Los otros 42 personajes. `def` son #define para elenco.glsl; los colores van
// en hexadecimal. `pose` ajusta hombros, patas, cola y forma de moverse.
const H = (c) => `hex(0x${c})`;
const V = (...n) => `vec${n.length}(${n.map((x) => (Number.isInteger(x) ? `${x}.` : x)).join()})`;
const colaAnimal = [[0, 0.40, -0.25], [0.22, 0.30, -0.36], [0.55, 0.26, -0.38], [0.80, 0.42, -0.34], [0.84, 0.72, -0.3], [0.78, 0.94, -0.28]];
const colaCorta = [[0, 0.45, -0.25], [0.2, 0.34, -0.38], [0.48, 0.26, -0.42], [0.68, 0.22, -0.4], [0.78, 0.14, -0.38]];
const colaAleta = [[0, 0.45, -0.25], [0.25, 0.32, -0.38], [0.55, 0.32, -0.42], [0.74, 0.46, -0.38]];

const OREJA_PUNTA = (x = 0.30, y = 0.62) => `c=smin(c,punta(a,vec3(.27,.30,-.02),vec3(${x},${y},-.02),.16,.55),.04);`;
const DENTRO_PUNTA = (col, x = 0.30, y = 0.62) => `if(id<1.5) c=mix(c,${H(col)},enCab*step(-.0,h.z)*step(.40,h.y)*smoothstep(.01,-.01,cap(vec3(a.xy,0.),vec3(.27,.34,0.),vec3(${x},${y - 0.05},0.),.085,.01)));`;
const OREJA_REDONDA = (x, y, R) => `c=smin(c,redondas(a,vec3(${x},${y},-.03),${R},1.),.04);`;
const DENTRO_REDONDA = (col, x, y, R) => `if(id<1.5) c=mix(c,${H(col)},enCab*step(-.05,h.z)*step(1.,length(h.xy/RC.xy))*disco(a.xy-vec2(${x}+.005,${y}),${R}*.60));`;
const OREJA_LADO = `c=smin(c,elipR(a-vec3(.56,.14,-.04),vec3(.21,.11,.06),.35),.04);`;
const DENTRO_LADO = (col) => `if(id<1.5) c=mix(c,${H(col)},enCab*step(.0,h.z+.05)*smoothstep(.01,-.01,elipR(vec3(a.x-.59,a.y-.13,0.),vec3(.13,.06,1.),.35)));`;
const FOSAS = (x, y, r, id = 1) => `if(id>${id - 0.5}&&id<${id + 0.5}&&h.z>.1) c=mix(c,${H('4A2A1E')},linea(length((a.xy-vec2(${x},${y}))*vec2(1.,1.3)),${r}));`;
const HOCICO = `hocico(h,r,vec3(0.,-.15,.40),vec3(.215,.155,.165));nariz(h,r,vec3(0.,-.07,.55),vec3(.07,.048,.045));`;
const HOCICO_LARGO = `c=smin(c,elip(h-vec3(0.,-.14,.22),vec3(.30,.26,.28)),.08);hocico(h,r,vec3(0.,-.20,.36),vec3(.285,.205,.25));`;
const CRIN = `une(r,smin(smin(elipR(h-vec3(-.07,.40,.20),vec3(.13,.20,.15),-.4),elipR(h-vec3(.07,.44,.14),vec3(.13,.16,.15),.4),.05),smin(length(h-vec3(0.,.44,-.12))-.20,length(h-vec3(0.,.16,-.38))-.24,.1),.06),10.);`;
const corona = (y, R) => `{vec3 q=h-vec3(0.,${y},-.02);float an=atan(q.x,q.z),R=${R};float al=.09+.085*abs(fract(an*5./6.2832)-.5)*2.;
  float t=max(abs(length(q.xz)-R-.10*q.y)-.022,abs(q.y-al*.5+.03)-al*.5-.03)-.012;une(r,t*.8,14.);
  float k=6.2832/5.,s=(floor(an/k)+0.)*k+k*.5;s=round(an/k)*k;vec3 b=vec3(sin(s+k*.5)*(R+.02),.19,cos(s+k*.5)*(R+.02));
  s=floor(an/k)*k;b=vec3(sin(s)*(R+.02),.185,cos(s)*(R+.02));vec3 b2=vec3(sin(s+k)*(R+.02),.185,cos(s+k)*(R+.02));
  une(r,min(length(q-b),length(q-b2))-.04,14.);}`;
const animal = (f, claro, hocico, extra = {}) => ({ PELO: H(f), CLARO: H(claro), HOCICO: H(hocico), CEJAS: '1', ...extra });
const objeto = (f, extra = {}) => ({ PELO: H(f), HOCICO: H(f), SIN_CUERPO: '1', SIN_CABEZA: '1', CUELLO: V(0, 0.95, 0), SUBE: V(0, 0, 0), GIRA: '.45', BRAZO_R: '.085', PIERNA_R: '.115', ...extra });
const poseObjeto = { hombro: [0.5, 0.85], L: 0.2, pata: [0.2, 0.11, 0.02] };

export const ELENCO = {
  s: { def: animal('5DBB46', 'E8F5B4', '5DBB46', { CEJAS: undefined, PANO: H('19B5A5'), RC: V(0.57, 0.41, 0.46), OJO: V(0.27, 0.34, 0.27), OJO_R: V(0.092, 0.11), BOCA: V(-0.13, 0.30, 0.9) }),
    cabeza: 'c=smin(c,length(a-vec3(.27,.31,.10))-.19,.06);', pinta: FOSAS(0.05, 0.03, 0.013) },
  l: { def: animal('EDAA3C', 'FBE3A8', 'FBE3A8', { NARIZ: H('B5523F'), PANO: H('3A86FF'), C1: H('B0601C'), COLA: '(.05-.01*(', COLA_PUNTA: '10.' }), colaR: '.05+.07*smoothstep(.62,.8,t)-.05*smoothstep(.9,1.,t)',
    cabeza: `${OREJA_REDONDA(0.36, 0.40, 0.15)}${HOCICO}{vec3 q=h-vec3(0.,.0,-.14);float an=atan(q.x,q.y);float k=1.+.055*cos(an*11.);une(r,elip(q,vec3(.76*k,.74*k,.30))*.85,10.);}`,
    pinta: DENTRO_REDONDA('F7CF8A', 0.36, 0.40, 0.15), pose: { cola: colaAnimal } },
  n: { def: objeto('F1F8FF', { SIN_PIES: '1', OJO: V(0.18, 0.0, 0.50), BOCA: V(-0.14, 0.10, 3), CLARO: undefined, MEJILLA: H('FF8FA8'), BRAZO_R: '.095' }),
    cabeza: 'c=length(h-vec3(0.,-.02,0.))-.52;c=smin(c,length(a-vec3(.50,-.12,-.02))-.33,.05);c=smin(c,length(h-vec3(.30,.30,-.05))-.33,.05);c=smin(c,length(h-vec3(-.34,.22,-.05))-.31,.05);c=smin(c,length(h-vec3(-.04,.46,-.08))-.31,.05);c=-smin(-c,h.y+.46,.10);',
    pinta: 'c=mix(c,hex(0x9CCBF5),smoothstep(-.05,-.50,h.y)*.8);', pose: { ...poseObjeto, hombro: [0.70, 0.88], L: 0.15, a0: 1.0, flota: 0.12 } },
  t: { def: animal('8FD060', 'F3E9A9', '8FD060', { CEJAS: '1', RC: V(0.47, 0.44, 0.43), OJO: V(0.18, 0.05, 0.395), BOCA: V(-0.15, 0.13, 2.4), C1: H('3E8E4E'), C2: H('C98B3A'), PANO: H('8A5CF0') }),
    cuerpo: 'une(r,elip(p-vec3(0.,.64,-.18),vec3(.70,.64,.40)),10.);une(r,length(vec2(elip(vec3(p.xy-vec2(0.,.64),0.),vec3(.68,.62,1.)),p.z+.05))-.055,11.);',
    pinta: `if(id>9.5&&id<10.5){vec2 q=p.xy*4.2;q.x+=.5*mod(floor(q.y),2.);vec2 f=abs(fract(q)-.5);c=mix(c,hex(0x2B6B3A),smoothstep(.40,.46,max(f.x,f.y)));}${FOSAS(0.035, -0.06, 0.011)}` },
  d: { def: animal('4BA3E8', 'F0F8FF', 'A9D8F7', { CEJAS: undefined, ALAS: '.13', PANO: H('F0414F'), RC: V(0.50, 0.48, 0.46), BOCA: V(-0.17, 0.13, 2.4), COLA: '1' }), colaR: '.17-.11*t',
    cabeza: 'c=smin(c,cap(h,vec3(0.,.40,-.08),vec3(0.,.66,-.22),.10,.02),.08);c=smin(c,elip(h-vec3(0.,-.10,.30),vec3(.24,.15,.24)),.08);hocico(h,r,vec3(0.,-.145,.44),vec3(.20,.095,.21));',
    cuerpo: 'd=smin(d,elipR(p-vec3(.86,.60,-.36),vec3(.20,.075,.06),-.5),.04);d=smin(d,elipR(p-vec3(.66,.68,-.36),vec3(.075,.19,.06),-.35),.04);', pose: { cola: colaAleta } },
  r: { def: animal('A9A9BC', 'F8E9EA', 'F8E9EA', { NARIZ: H('F07C8C'), PANO: H('F08A24'), COLA: '1', COLA_ID: '10.', C1: H('F09AA4') }), colaR: '.036-.018*t',
    cabeza: `${OREJA_REDONDA(0.50, 0.36, 0.27)}hocico(h,r,vec3(0.,-.14,.38),vec3(.19,.14,.165));nariz(h,r,vec3(0.,-.08,.54),vec3(.055,.045,.04));bigotes(a,r,vec3(.17,-.13,.46));`,
    pinta: DENTRO_REDONDA('F7A8B4', 0.50, 0.36, 0.27), pose: { cola: colaAnimal } },
  c: { def: animal('A4683A', 'DDB07C', 'DDB07C', { RC: V(0.45, 0.48, 0.44), OJO: V(0.19, 0.10, 0.395), BOCA: V(-0.27, 0.13, 2.2), C1: H('4E2F1E'), PANO: H('19B5A5'), COLA: '1', COLA_ID: '10.' }), colaR: '.06+.07*sin(t*3.)',
    cabeza: `${OREJA_PUNTA(0.29, 0.64)}${HOCICO_LARGO}${CRIN}`, pinta: `${DENTRO_PUNTA('DDB07C', 0.29, 0.64)}${FOSAS(0.10, -0.13, 0.020, 2)}`, pose: { cola: colaCorta } },
  'ñ': { def: animal('7D8595', 'B9C0CC', 'B4BAC6', { RC: V(0.46, 0.47, 0.44), OJO: V(0.20, 0.08, 0.395), BOCA: V(-0.29, 0.12, 2.2), C1: H('3E3230'), C2: H('F1E4C3'), PANO: H('3A86FF'), COLA: '1', COLA_PUNTA: '10.' }), colaR: '.035+.05*smoothstep(.6,.8,t)-.04*smoothstep(.9,1.,t)',
    cabeza: `${OREJA_LADO}${HOCICO_LARGO}nariz(h,r,vec3(0.,-.10,.55),vec3(.12,.06,.05));une(r,smin(smin(cap(a,vec3(.20,.36,.0),vec3(.50,.40,.0),.085,.07),cap(a,vec3(.50,.40,.0),vec3(.60,.62,.02),.07,.05),.05),cap(a,vec3(.60,.62,.02),vec3(.48,.80,.04),.05,.015),.04),11.);une(r,smin(elipR(h-vec3(-.06,.42,.18),vec3(.11,.16,.12),-.4),elipR(h-vec3(.07,.44,.14),vec3(.11,.14,.12),.4),.05),10.);`,
    pinta: DENTRO_LADO('B4BAC6'), pose: { cola: colaCorta } },
  vv: { def: animal('FBFBFB', 'FBFBFB', 'FFB4C2', { RC: V(0.47, 0.47, 0.44), OJO: V(0.20, 0.09, 0.40), BOCA: V(-0.28, 0.13, 2.2), C2: H('F1DFB4'), C1: H('4A3A38'), PANO: H('E23D6E'), COLA: '1', COLA_PUNTA: '10.' }), colaR: '.032+.05*smoothstep(.6,.8,t)-.04*smoothstep(.9,1.,t)',
    cabeza: `${OREJA_LADO}${HOCICO_LARGO}une(r,cap(a,vec3(.24,.36,.0),vec3(.36,.62,.03),.08,.03),11.);`,
    pinta: `if(id<1.5){vec3 n=hex(0x4A3A38);if(enCab>.5){c=mix(c,n,smoothstep(.02,-.02,elipR(vec3(h.x-.24,h.y-.16,0.),vec3(.20,.24,1.),.4)));c=mix(c,n,step(.45,-h.x)*step(-.1,h.y));}else{c=mix(c,n,smoothstep(.02,-.02,elip(p-vec3(-.34,.62,.22),vec3(.20,.17,.4))));c=mix(c,n,smoothstep(.02,-.02,elip(p-vec3(.30,.42,.30),vec3(.17,.14,.4))));c=mix(c,n,disco(p.xy-vec2(.0,.55),.22)*step(p.z,-.1));}}${DENTRO_LADO('FFB4C2')}${FOSAS(0.10, -0.15, 0.022, 2)}`, pose: { cola: colaAnimal } },
  b: { def: animal('3F86DB', 'EAF6FF', '3F86DB', { CEJAS: undefined, ALAS: '.15', RC: V(0.62, 0.50, 0.50), OJO: V(0.26, 0.04, 0.445), BOCA: V(-0.13, 0.22, 1.3), TORSO: V(0.52, 0.52, 0.44), PANZA: V(0.38, 0.38), C1: H('7FD4FF'), PANO: H('8A5CF0'), COLA: '1' }), colaR: '.19-.12*t',
    cabeza: 'une(r,smin(cap(h,vec3(0.,.46,-.02),vec3(0.,.62,-.02),.05,.045),smin(cap(a,vec3(0.,.62,-.02),vec3(.15,.70,-.02),.05,.055),cap(a,vec3(.15,.70,-.02),vec3(.22,.60,-.02),.05,.05),.03),.04),10.);',
    cuerpo: 'd=smin(d,elipR(p-vec3(.92,.60,-.36),vec3(.21,.08,.06),-.5),.04);d=smin(d,elipR(p-vec3(.70,.70,-.36),vec3(.08,.20,.06),-.35),.04);',
    pinta: 'if(id<1.5) c=mix(c,CLARO,enCab*step(.0,h.z)*smoothstep(-.21,-.25,h.y));', pose: { cola: colaAleta } },
  g: { def: animal('F39A35', 'FFF1D6', 'FFF1D6', { NARIZ: H('F07C8C'), PANO: H('F0414F'), COLA: '1' }), colaR: '.075-.02*t',
    cabeza: `${OREJA_PUNTA()}${HOCICO}bigotes(a,r,vec3(.19,-.13,.46));`,
    pinta: `if(id<1.5){float f=max(max(smoothstep(.03,.02,abs(h.x))*step(.24,h.y),smoothstep(.03,.02,abs(a.x-.10))*step(.28,h.y)),smoothstep(.025,.015,abs(h.y-.02-.12*step(.0,h.y-.08)))*step(.42,a.x))*enCab*step(-.1,h.z);f=max(f,(1.-enCab)*smoothstep(.1,.3,sin(p.y*26.)-.6)*step(.33,abs(p.x)));c=mix(c,hex(0xC96A16),f);}${DENTRO_PUNTA('F9A9B0')}`, pose: { cola: colaAnimal } },
  y: { def: animal('D09468', 'F6DDB0', 'F6DDB0', { CEJAS: undefined, PESTANAS: '1', RC: V(0.45, 0.48, 0.44), OJO: V(0.19, 0.10, 0.395), BOCA: V(-0.27, 0.13, 2.2), C1: H('F8D884'), C2: H('FF6FA5'), C3: H('FFE27A'), PANO: H('F08A24'), COLA: '1', COLA_ID: '10.' }), colaR: '.06+.07*sin(t*3.)',
    cabeza: `${OREJA_PUNTA(0.29, 0.64)}${HOCICO_LARGO}${CRIN}{vec3 q=h-vec3(-.36,.36,.20);float an=atan(q.y,q.x);float k=.13*(.78+.22*cos(an*5.));une(r,elip(q,vec3(k,k,.04))*.7,11.);une(r,length(q-vec3(0.,0.,.03))-.045,12.);}`,
    pinta: `${DENTRO_PUNTA('F6DDB0', 0.29, 0.64)}${FOSAS(0.10, -0.13, 0.020, 2)}`, pose: { cola: colaCorta } },
  f: { def: animal('8298AC', 'E3ECF2', 'E3ECF2', { ALAS: '.12', RC: V(0.52, 0.48, 0.47), PANO: H('19B5A5'), OJO: V(0.20, 0.06, 0.43), OJO_R: V(0.088, 0.108) }),
    cabeza: 'une(r,smin(elip(a-vec3(.09,-.15,.42),vec3(.135,.115,.13)),1e3,.02),2.);nariz(h,r,vec3(0.,-.06,.53),vec3(.07,.048,.045));bigotes(a,r,vec3(.17,-.14,.48));', pose: { ancho: 0.05 } },
  h: { def: animal('B5432F', 'E08A68', 'B5432F', { TORSO: V(0.36, 0.42, 0.34), TORSO_Y: '.55', PANZA: V(0.22, 0.26), RC: V(0.50, 0.46, 0.45), BOCA: V(-0.15, 0.14, 2.4), BRAZO_R: '.085', PIERNA_R: '.11', PANO: H('3A86FF'), LISO: '.35' }),
    cabeza: 'une(r,min(cap(a,vec3(.14,.40,.10),vec3(.26,.66,.12),.026,.022),min(cap(a,vec3(.26,.66,.12),vec3(.44,.72,.16),.022,.02),length(a-vec3(.46,.72,.16))-.055)),8.);',
    cuerpo: 'vec3 s=vec3(abs(p.x),p.yz);d=smin(d,min(cap(s,vec3(.28,.58,.05),vec3(.56,.52,.10),.065,.055),cap(s,vec3(.56,.52,.10),vec3(.62,.30,.14),.055,.06)),.03);' },
  z: { def: animal('F07A28', 'FFFFFF', 'FFFFFF', { PANO: H('E23D6E'), COLA: '1' }), colaR: '.05+.15*sin(min(t*1.15,1.)*3.1)',
    cabeza: `${OREJA_PUNTA(0.33, 0.68)}hocico(h,r,vec3(0.,-.16,.40),vec3(.19,.13,.21));nariz(h,r,vec3(0.,-.10,.60),vec3(.06,.045,.04));`,
    pinta: `${DENTRO_PUNTA('4A2C22', 0.33, 0.68)}if(id<1.5&&p.x>.55&&enCab<.5) c=mix(c,vec3(1.),smoothstep(.70,.74,p.y+.05*sin(p.x*40.)));if(id<1.5&&enCab>.5&&h.z>-.1) c=mix(c,vec3(1.),smoothstep(.02,-.02,elipR(vec3(a.x-.30,a.y+.20,0.),vec3(.24,.17,1.),.5)));for(int i=0;i<2;i++) if(id<1.5&&enCab<.5) c=mix(c,hex(0x4A2C22),smoothstep(.02,-.02,length(p-uMano[i])-.19));`, pose: { cola: colaAnimal } },
  ll: { def: animal('F3E2C2', 'FFFAEE', 'FFFAEE', { NARIZ: H('D98A7A'), RC: V(0.44, 0.47, 0.43), OJO: V(0.19, 0.06, 0.385), PESTANAS: '1', CEJAS: undefined, C1: H('FFF9EC'), PANO: H('8A5CF0') }),
    cabeza: 'c=smin(c,elipR(a-vec3(.27,.58,-.04),vec3(.09,.25,.06),-.15),.04);hocico(h,r,vec3(0.,-.16,.38),vec3(.19,.145,.17));nariz(h,r,vec3(0.,-.09,.53),vec3(.055,.04,.04));{float m=length(h-vec3(0.,.44,.12))-.17;m=smin(m,length(a-vec3(.17,.40,.12))-.13,.04);m=smin(m,length(a-vec3(.09,.36,.26))-.10,.04);une(r,m,10.);}',
    cuerpo: '{vec3 q=p-vec3(0.,.62,0.);float an=atan(q.x,q.z);d-=.022*(sin(an*9.)*sin(q.y*16.));}',
    pinta: `if(id<1.5) c=mix(c,${H('F7B2B0')},enCab*step(-.03,h.z)*step(.42,h.y)*smoothstep(.01,-.01,elipR(vec3(a.x-.27,a.y-.58,0.),vec3(.045,.17,1.),-.15)));` },
  gu: { def: animal('F0B63C', 'FFF3CF', 'FFF3CF', { PANO: H('F0414F'), COLA: '1' }), colaR: '.065-.01*t',
    cabeza: `${OREJA_REDONDA(0.38, 0.40, 0.16)}${HOCICO}`,
    pinta: `if(id<1.5){vec3 n=hex(0x4A2E1A);vec3 q=enCab>.5?h:p;vec2 g=enCab>.5&&h.z>0.?q.xy*7.5+.3:vec2(atan(q.x,q.z+.001)*3.2,q.y*7.5);g.x+=.5*mod(floor(g.y),2.);float s=smoothstep(.24,.19,length(fract(g)-.5));if(enCab>.5) s*=step(.20,h.y+.5*step(h.z,.0)); else s*=1.-step(.1,p.z)*smoothstep(.06,.0,elip(vec3(p.x,p.y-.56,0.),vec3(.29,.34,1.)));c=mix(c,n,s);if(enCab>.5&&h.z>.1) c=mix(c,n,linea(cap(vec3(a.xy,0.),vec3(.15,-.02,0.),vec3(.215,-.19,0.),0.,0.),.016));}${DENTRO_REDONDA('FFF3CF', 0.38, 0.40, 0.16)}`, pose: { cola: colaAnimal } },
  ce: { def: animal('FFFFFF', 'FFFFFF', '6E6E7C', { CEJAS: undefined, RC: V(0.45, 0.48, 0.44), OJO: V(0.19, 0.10, 0.395), BOCA: V(-0.27, 0.13, 2.2), TINTA: H('26222C'), C1: H('2A2630'), PANO: H('F08A24'), COLA: '1', COLA_PUNTA: '10.' }), colaR: '.035+.05*smoothstep(.6,.8,t)-.04*smoothstep(.9,1.,t)',
    cabeza: `${OREJA_PUNTA(0.31, 0.62)}${HOCICO_LARGO}${CRIN}`,
    pinta: `if(id<1.5){vec3 n=hex(0x2A2630);float s;if(enCab>.5) s=smoothstep(.15,.4,sin((h.y+.55*a.x*a.x+.25*a.x)*24.))*step(.02,max(a.x-.24,max(h.y-.20,-h.z))); else s=smoothstep(.15,.4,sin((p.y-.25*p.x*p.x)*25.))*(1.-step(.1,p.z)*smoothstep(.02,-.02,elip(vec3(p.x,p.y-.56,0.),vec3(.22,.30,1.))));c=mix(c,n,s);}${FOSAS(0.10, -0.13, 0.020, 2)}`, pose: { cola: colaCorta } },
  ch: { def: animal('E4DAC6', 'FBF6EA', 'FBF6EA', { NARIZ: H('8A5A4A'), C1: H('FFFDF5'), C2: H('A8875A'), PANO: H('19B5A5') }),
    cabeza: `${OREJA_LADO}${HOCICO}une(r,smin(cap(a,vec3(.17,.38,.02),vec3(.27,.66,-.06),.085,.06),cap(a,vec3(.27,.66,-.06),vec3(.42,.76,-.22),.06,.02),.05),11.);`,
    cuerpo: 'une(r,smin(cap(p,vec3(0.,1.13,.42),vec3(.01,.90,.50),.075,.02),cap(p,vec3(.05,1.12,.42),vec3(.05,.95,.48),.05,.02),.03),10.);',
    pinta: `${DENTRO_LADO('F2B8A8')}if(id>10.5&&id<11.5) c*=.82+.18*smoothstep(-.2,.3,sin(h.y*60.));` },
  qu: { def: animal('1FA866', 'E8383C', '1FA866', { CEJAS: undefined, ALAS: '.18', PATAS_AVE: '1', PIE_ID: '6.', PICO: H('FFC21F'), RC: V(0.46, 0.45, 0.43), OJO: V(0.20, 0.07, 0.385), BOCA: V(-9, 0.1, 1), C1: H('E8383C'), C2: H('18C5A0'), PANO: H('3A86FF'), COLA: '1', COLA_ID: '11.' }), colaR: '.05+.05*sin(t*3.1)',
    cabeza: 'une(r,min(elip(h-vec3(0.,-.09+.02*uBoca,.44),vec3(.10,.07,.16)),elip(h-vec3(0.,-.14-.05*uBoca,.42),vec3(.075,.035,.13))),6.);{float m=1e3;for(int i=0;i<5;i++){float f=float(i);m=smin(m,cap(h,vec3(0.,.36-.05*f,.16-.13*f),vec3(0.,.62-.07*f,.14-.17*f),.07,.03),.05);}une(r,m,11.);}',
    pose: { cola: [[0, 0.45, -0.3], [0.2, 0.30, -0.44], [0.46, 0.16, -0.46], [0.74, 0.12, -0.42], [0.95, 0.26, -0.38]], pata: [0.17, 0.05, 0.02] } },
  ge: { def: { PELO: H('9A5B28'), HOCICO: H('9A5B28'), COL_CUERPO: H('4DAF50'), RC: V(0.46, 0.46, 0.26), OJO: V(0.17, 0.05, 0.225), BOCA: V(-0.13, 0.14, 2.4), TINTA: H('FFF3D8'), TORSO: V(0.14, 0.42, 0.13), TORSO_Y: '.55', ALAS: '.13', PIERNA_R: '.12', C1: H('FFC91F'), SUBE: V(0, 0.40, 0.02) },
    cabeza: '{float an=atan(h.x,h.y),k=6.2832/13.;for(int j=0;j<2;j++){float o=float(j)*.5;float s=(round(an/k-o)+o)*k;vec3 q=h;q.xy=rot(-s)*q.xy;une(r,elip(q-vec3(0.,.56,-.04-.06*float(j)),vec3(.115,.23,.045))*.85,10.);}}',
    pinta: 'if(id<1.5&&enCab>.5){vec2 g=h.xy*13.;c*=.86+.22*smoothstep(.35,.2,length(fract(vec2(g.x+.5*mod(floor(g.y),2.),g.y))-.5))*smoothstep(.27,.33,length(h.xy));}', pose: { hombro: [0.10, 0.72], L: 0.25, pata: [0.14, 0.12, 0.04], a0: 0.95 } },
  es: { def: objeto('FFC928', { OJO: V(0.15, 0.04, 0.27), OJO_R: V(0.07, 0.09), BOCA: V(-0.12, 0.10, 3), BRAZO_R: '.15', PIERNA_R: '.14', LISO: '.2', SIN_BRAZOS: '1', SIN_PIES: '1' }),
    cabeza: 'c=elip(h,vec3(.40,.38,.27));c=smin(c,cap(h,vec3(0.,.15,0.),vec3(0.,.80,0.),.25,.05),.16);', 
    cuerpo: 'd=1e3;for(int i=0;i<2;i++){float s=i==0?-1.:1.;d=smin(d,cap(p,vec3(s*.12,1.0,0.),uMano[i],.24,.055),.14);d=smin(d,cap(p,vec3(s*.10,.80,0.),uPie[i],.25,.06),.14);}d=smin(d,elip(p-vec3(0.,.95,0.),vec3(.40,.38,.27)),.12);',
    pose: { hombro: [0.12, 1.0], L: 0.34, a0: 1.80, d0: 0.05, arriba: 0.08, pata: [0.42, 0.08, 0] } },
  an: { def: objeto('5E8AD0', { SIN_PIES: '1', OJO: V(0.12, 0.04, 0.30), OJO_R: V(0.062, 0.08), BOCA: V(-0.09, 0.08, 3.5), C1: H('34568F'), BRAZO_ID: '10.', LISO: '.4', PIERNA_R: '.1' }),
    cabeza: 'c=elip(h-vec3(0.,-.02,.06),vec3(.31,.31,.25));{float m=cap(h,vec3(0.,-.72,0.),vec3(0.,.52,0.),.085,.075);m=smin(m,length(vec2(length(h.xy-vec2(0.,.70))-.15,h.z))-.055,.03);m=min(m,cap(a,vec3(0.,.40,0.),vec3(.40,.40,0.),.065,.065));m=min(m,length(a-vec3(.40,.40,0.))-.095);vec2 q=h.xy-vec2(0.,-.18);float ar=q.y<-.12?abs(length(q)-.62):length(vec2(abs(q.x)-.607,q.y+.12));m=smin(m,length(vec2(ar,h.z))-.08,.05);m=smin(m,cap(a,vec3(.61,-.32,0.),vec3(.63,-.08,0.),.15,.02),.04);une(r,m,10.);}',
    pose: { ...poseObjeto, hombro: [0.27, 0.90], L: 0.20 } },
  ar: { def: animal('C46A2B', 'F9DDB4', 'F9DDB4', { PANO: H('F08A24'), COLA: '1' }), colaR: '.10+.14*sin(min(t*.95,1.)*3.)',
    cabeza: `${OREJA_PUNTA(0.33, 0.60)}${HOCICO}une(r,caja(h-vec3(0.,-.245-.02*uBoca,.525),vec3(.04,.04,.02),.012),12.);`,
    pinta: `${DENTRO_PUNTA('F9DDB4', 0.33, 0.60)}if(id<1.5&&p.x>.5&&enCab<.5) c=mix(c,hex(0xE59A58),.35);`, defs2: 1, pose: { cola: [[0, 0.35, -0.25], [0.32, 0.26, -0.38], [0.66, 0.40, -0.40], [0.80, 0.78, -0.38], [0.74, 1.12, -0.36], [0.94, 1.26, -0.34]] } },
  al: { def: animal('8A5A34', 'C29564', 'C29564', { RC: V(0.46, 0.47, 0.44), OJO: V(0.20, 0.09, 0.395), BOCA: V(-0.29, 0.13, 2.2), C2: H('F0DDB6'), PANO: H('8A5CF0') }),
    cabeza: `${OREJA_LADO.replace('.14,-.04', '.06,-.04')}${HOCICO_LARGO}nariz(h,r,vec3(0.,-.10,.55),vec3(.13,.065,.05));{float m=cap(a,vec3(.17,.38,-.02),vec3(.44,.46,-.04),.06,.055);m=smin(m,elipR(a-vec3(.62,.56,-.04),vec3(.22,.13,.05),-.5),.05);m=smin(m,cap(a,vec3(.44,.50,-.04),vec3(.42,.70,0.),.045,.03),.04);m=smin(m,cap(a,vec3(.58,.58,-.04),vec3(.57,.80,0.),.045,.03),.04);m=smin(m,cap(a,vec3(.72,.62,-.04),vec3(.74,.82,0.),.045,.03),.04);une(r,m,11.);}`,
    pinta: `if(id<1.5) c=mix(c,${H('C29564')},enCab*step(.0,h.z+.05)*smoothstep(.01,-.01,elipR(vec3(a.x-.59,a.y-.05,0.),vec3(.13,.06,1.),.35)));` },
  ez: { def: { PELO: H('F2AD98'), HOCICO: H('F2AD98'), COL_CUERPO: H('F2AD98'), RC: V(0.33, 0.31, 0.31), SUBE: V(0, 0.62, 0.06), GIRA: '.7', OJO: V(0.15, 0.06, 0.27), OJO_R: V(0.082, 0.10), PESTANAS: '1', BOCA: V(-9, 0.1, 1), TORSO: V(0.08, 0.3, 0.08), TORSO_Y: '1.05', PATAS_AVE: '1', PIE_ID: '13.', C4: H('F2AD98'), PICO: H('FFA23A'), C1: H('34323E'), C2: H('FFFFFF'), ALAS: '.21', BRAZO_ID: '10.', MEJILLA: H('F0707C') },
    cabeza: 'une(r,min(elip(h-vec3(0.,-.07+.02*uBoca,.34),vec3(.13,.05,.17)),elip(h-vec3(0.,-.11-.05*uBoca,.31),vec3(.105,.03,.14))),6.);c=smin(c,min(cap(h,vec3(0.,.26,0.),vec3(.0,.44,-.03),.04,.018),cap(a,vec3(0.,.26,0.),vec3(.10,.41,-.03),.04,.018)),.03);',
    cuerpo: 'd=smin(d,cap(p,vec3(0.,.80,.10),vec3(0.,1.45,.04),.13,.10),.05);{float m=elip(p-vec3(0.,.62,-.02),vec3(.50,.38,.44));vec3 q=p-vec3(0.,.62,0.);m-=.018*sin(atan(q.x,q.z)*10.)*sin(q.y*18.);une(r,m*.9,10.);une(r,elip(p-vec3(0.,.92,.08),vec3(.22,.10,.20))-.012*sin(atan(p.x,p.z)*9.),11.);une(r,smin(length(p-vec3(.34,.62,-.42))-.19,length(p-vec3(.12,.80,-.46))-.18,.05),11.);}',
    pose: { hombro: [0.40, 0.82], L: 0.22, pata: [0.17, 0.05, 0.02] } },
  em: { def: objeto('B4C4D6', { OJO: V(0.16, 0.18, 0.36), BOCA: V(0.02, 0.10, 3), C1: H('8597AC'), BRAZO_ID: '10.', PIE_ID: '10.', LISO: '.45', GIRA: '.4', MEJILLA: H('FF8FA8') }),
    cabeza: 'c=cono(h-vec3(0.,.17,0.),.13,.60,.40,.03);une(r,cil(h-vec3(0.,.58,0.),.66,.06,.055),10.);c=smin(c,cil(h-vec3(0.,-.38,0.),.14,.22,.04),.05);une(r,cil(h-vec3(0.,-.22,0.),.17,.035,.03),10.);', pose: { ...poseObjeto, hombro: [0.30, 1.0], L: 0.24, pata: [0.15, 0.10, 0.02] } },
  ey: { def: { PELO: H('F7CBA2'), HOCICO: H('F7CBA2'), COL_CUERPO: H('7C48C8'), CLARO: H('EFE0FF'), PIEL_MANOS: '1', CEJAS: '1', RC: V(0.47, 0.46, 0.44), OJO: V(0.18, 0.03, 0.405), BOCA: V(-0.20, 0.10, 2.8), C1: H('F4F4F6'), C2: H('D8323E'), PANO: H('FFFFFF'), LUNAR: H('3A3038') },
    cabeza: `{float b=elip(h-vec3(0.,-.30,.14),vec3(.40,.28,.36));b=smin(b,cap(h,vec3(0.,-.40,.34),vec3(0.,-.62,.42),.18,.05),.10);b=max(b,-elip(h-vec3(0.,-.17,.52),vec3(.19,.115,.24)));une(r,b,10.);une(r,elipR(a-vec3(.085,-.125,.455),vec3(.105,.04,.05),.25),10.);une(r,length(h-vec3(0.,-.055,.45))-.055,13.);une(r,min(length(a-vec3(.42,.06,.0))-.12,1e3),10.);}${corona(0.40, 0.33)}`,
    cuerpo: '{vec3 q=p-vec3(0.,.56,-.22);q.z*=1.8;une(r,cono(q,.70,.36,.50,.10)*.55,11.);}', C4: 'F2B48C' },
  xi: { def: objeto('FFC51C', { OJO: V(0.17, 0.20, 0.30), OJO_R: V(0.085, 0.10), BOCA: V(-0.20, 0.13, 2.4), SIN_PIES: '1', C1: H('2E2D38'), C2: H('BFE6FF'), C3: H('FFFFFF'), LISO: '.6', GIRA: '.35', BRAZO_R: '.08', SUBE: V(0, -0.17, 0) }),
    cabeza: 'c=caja(h-vec3(0.,-.22,.0),vec3(.62,.25,.44),.13);c=smin(c,caja(h-vec3(0.,.20,-.06),vec3(.45,.30,.34),.13),.05);une(r,caja(h-vec3(0.,.20,.08),vec3(.36,.19,.215),.07),11.);une(r,caja(h-vec3(0.,.57,-.05),vec3(.20,.08,.10),.03),12.);une(r,elip(a-vec3(.45,-.16,.42),vec3(.085,.085,.05)),12.);une(r,caja(h-vec3(0.,-.42,.42),vec3(.56,.055,.06),.04),14.);{vec3 w=a-vec3(.50,-.55,.22);w.z=abs(h.z)-.24;une(r,cil(w.yxz,.22,.10,.05),10.);une(r,cil(w.yxz,.10,.115,.02),14.);}',
    pinta: 'if(id<1.5&&abs(h.y+.05)<.05&&(a.x>.30||h.z<.2)) c=mod(floor(h.x*20.)+floor(h.z*20.)+floor((h.y+.05)*20.),2.)<.5?hex(0x2E2D38):vec3(1.);if(id>11.5&&id<12.5&&h.y>.4){float t=1.;vec2 q=h.xy-vec2(0.,.57);t=min(t,min(abs(q.x+.13)+step(.045,abs(q.y)),abs(q.y-.04)+step(.045,abs(q.x+.13))));t=min(t,abs(abs(q.x+.04)-(.045-q.y)*.42)+step(.045,abs(q.y)));t=min(t,abs(abs(q.x-.055)-abs(q.y)*.85)+step(.045,abs(q.y)));t=min(t,abs(q.x-.14)+step(.045,abs(q.y)));c=mix(c,hex(0x2E2D38),smoothstep(.014,.008,t));}', METAL: 'C9D2DC', pose: { ...poseObjeto, hombro: [0.60, 0.64], L: 0.17 } },
  oc: { def: { PELO: H('F2BE94'), HOCICO: H('F2BE94'), COL_CUERPO: H('FFFFFF'), PIEL_MANOS: '1', PESTANAS: '1', CEJAS: '1', RC: V(0.46, 0.46, 0.44), OJO: V(0.18, 0.0, 0.405), BOCA: V(-0.19, 0.11, 2.8), C1: H('6B3D22'), C2: H('3A86FF'), C3: H('8FD0F5'), METAL: H('D5DEE8') },
    cabeza: '{float m=max(elip(h-vec3(0.,.05,-.05),vec3(.52,.51,.48)),-elip(h-vec3(0.,-.14,.40),vec3(.41,.40,.46)));m=smin(m,length(h-vec3(0.,.60,-.08))-.21,.05);une(r,m*.85,10.);une(r,length(vec2(elip(vec3(h.xy-vec2(0.,.05),h.z+.02),vec3(.53,.52,.50)),h.y-.30-.0*h.z))-.022,13.);vec3 q=h-vec3(0.,.33,.42);q.yz=rot(-.35)*q.yz;une(r,cil(q.xzy,.11,.022,.015),14.);}',
    cuerpo: '{vec3 s=vec3(abs(p.x),p.yz);float m=min(cap(s,vec3(.24,1.02,.18),vec3(.20,.82,.36),.026,.026),cap(s,vec3(.20,.82,.36),vec3(.0,.66,.42),.026,.026));une(r,m,11.);une(r,cap(p,vec3(0.,.66,.42),vec3(.07,.52,.42),.026,.026),11.);une(r,length((p-vec3(.08,.49,.42))*vec3(1.,1.,1.6))-.07,14.);}',
    pinta: 'if(id<1.5&&enCab<.5&&p.z>.1){c=mix(c,hex(0x8FD0F5),step(.55,p.y)*smoothstep(.0,-.02,abs(p.x)-(p.y-.55)*.42));c=mix(c,hex(0xC9D6E2),linea(abs(p.x),.008)*step(p.y,.55)*step(.2,p.y));}', C4: 'FFFFFF' },
  pl: { def: objeto('E2703A', { OJO: V(0.19, 0.12, 0.53), BOCA: V(-0.03, 0.12, 2.6), C1: H('FFDDA0'), C2: H('E2703A'), BRAZO_ID: '11.', PIE_ID: '11.', LISO: '.15', GIRA: '.6' }),
    cabeza: 'c=length(h)-.58;{vec3 q=h;q.xy=rot(.16)*q.xy;q.yz=rot(.36)*q.yz;float l=length(q.xz);vec2 w=vec2(abs(l-.80)-.10,abs(q.y)-.016);une(r,length(max(w,0.))+min(max(w.x,w.y),0.)-.014,10.);}',
    pinta: 'if(id<1.5){float s=sin(h.y*15.+.8*sin(h.x*4.+1.));c=mix(c,hex(0xF7A66B),smoothstep(.2,.5,s)*.75);c=mix(c,hex(0xC2501F),smoothstep(-.6,-.85,s)*.5);}if(id>9.5&&id<10.5){vec3 q=h;q.xy=rot(.16)*q.xy;q.yz=rot(.36)*q.yz;c=mix(c,hex(0xF2A85C),linea(abs(length(q.xz)-.80),.022));}', pose: { ...poseObjeto, hombro: [0.44, 0.62], L: 0.19, pata: [0.2, 0.12, 0.04] } },
  cl: { def: objeto('3A3A4A', { ESCLERA: '1', TINTA: H('FFFFFF'), OJO: V(0.105, 0.22, 0.205), OJO_R: V(0.078, 0.095), BOCA: V(0.04, 0.08, 3.4), LISO: '.7', METAL: H('E3E8F0'), GIRA: '.35', BRAZO_R: '.07', PIERNA_R: '.1' }),
    cabeza: 'c=cil(h-vec3(0.,.12,0.),.22,.62,.04);c=smin(c,cono(h-vec3(0.,-.50,0.),.44,.21,.20,.02),.06);c=smin(c,cap(h,vec3(0.,.74,0.),vec3(0.,.98,-.03),.13,.05),.04);une(r,cil(h-vec3(0.,.70,0.),.235,.03,.02),14.);une(r,cil(h-vec3(0.,-.12,0.),.24,.03,.02),14.);une(r,cil(h-vec3(0.,-.69,0.),.45,.03,.02),14.);une(r,min(length(h-vec3(0.,.52,.21)),min(length(h-vec3(0.,-.24,.23)),length(h-vec3(0.,-.38,.27))))-.055,14.);une(r,cap(h,vec3(.12,.60,.20),vec3(.21,.40,.12),.02,.02),14.);', pose: { ...poseObjeto, hombro: [0.20, 0.92], L: 0.21, pata: [0.17, 0.10, 0.02] } },
  bl: { def: objeto('F0465A', { OJO: V(0.15, 0.08, 0.345), OJO_R: V(0.072, 0.092), BOCA: V(-0.07, 0.11, 2.8), TINTA: H('FFFFFF'), C1: H('FFC928'), C2: H('3A86FF'), LISO: '.3', GIRA: '.35' }),
    cabeza: 'c=caja(h,vec3(.36,.255,.345),.05);{vec3 q=h-vec3(.03,.51,0.);q.xz=rot(.22)*q.xz;une(r,caja(q,vec3(.35,.25,.34),.05),10.);q=h-vec3(-.02,-.51,0.);q.xz=rot(-.12)*q.xz;une(r,caja(q,vec3(.38,.25,.36),.05),11.);}',
    pinta: 'if(id>9.5&&id<10.5){vec3 q=h-vec3(.03,.51,0.);q.xz=rot(.22)*q.xz;if(q.z>.3){float t=min(abs(abs(q.x)-(.14-q.y)*.40),abs(q.y+.04)+step(.08,abs(q.x)));c=mix(c,vec3(1.),step(abs(q.y),.14)*smoothstep(.026,.018,t));}}if(id>10.5&&id<11.5){vec3 q=h-vec3(-.02,-.51,0.);q.xz=rot(-.12)*q.xz;if(q.z>.3){float t=abs(q.x+.08)+step(.14,abs(q.y));t=min(t,q.x>-.08?min(abs(length(vec2(max(q.x,0.),q.y-.07))-.07),abs(length(vec2(max(q.x,0.),q.y+.07))-.07)):1.);if(q.x>-.08&&q.x<0.)t=min(t,min(abs(abs(q.y)-.14),abs(q.y)));c=mix(c,vec3(1.),smoothstep(.026,.018,t));}}', pose: { ...poseObjeto, hombro: [0.36, 0.95], L: 0.2, pata: [0.2, 0.10, 0.02] } },
  gl: { def: objeto('F04A5E', { CUELLO: V(0, 0.75, 0), SUBE: V(0, 0.50, 0), GIRA: '1.', SIN_PIES: '1', OJO: V(0.19, 0.05, 0.505), BOCA: V(-0.16, 0.15, 2.2), C1: H('F7F1E4'), LISO: '.95' }),
    cabeza: 'c=smin(elip(h,vec3(.57,.60,.55)),cap(h,vec3(0.,-.42,0.),vec3(0.,-.62,0.),.20,.05),.14);c=smin(c,cono(h-vec3(0.,-.69,0.),.09,.035,.04,.012),.02);{float m=1e3;vec3 u=vec3(0.,-.72,0.);for(int i=1;i<9;i++){float f=float(i)/8.;vec3 v=vec3(.09*sin(f*8.),-.72-.50*f,.04*cos(f*8.));m=min(m,cap(h,u,v,.013,.013));u=v;}une(r,m,10.);}',
    pinta: 'if(id<1.5) c=mix(c,vec3(1.),.75*smoothstep(.01,-.02,elipR(vec3(h.x+.28,h.y-.30,0.),vec3(.06,.14,1.),.65))*step(0.,h.z));', pose: { ...poseObjeto, hombro: [0.50, 1.05], L: 0.17, flota: 0.10 } },
  fl: { def: animal('F773A6', 'FFC2DA', 'F773A6', { CEJAS: undefined, PESTANAS: '1', ALAS: '.17', PATAS_AVE: '1', PIE_ID: '13.', C4: H('F0588F'), PICO: H('FFE9D6'), RC: V(0.40, 0.39, 0.38), SUBE: V(0, 0.47, 0.06), OJO: V(0.175, 0.07, 0.34), BOCA: V(-9, 0.1, 1), TORSO: V(0.42, 0.34, 0.40), TORSO_Y: '.74', PANZA: V(0.24, 0.2), PANO: H('3A86FF') }),
    cabeza: 'une(r,min(smin(elip(h-vec3(0.,-.08+.02*uBoca,.40),vec3(.14,.095,.18)),cap(h,vec3(0.,-.09,.50),vec3(0.,-.24,.60),.08,.035),.05),elip(h-vec3(0.,-.14-.05*uBoca,.38),vec3(.09,.035,.12))),6.);c=smin(c,min(cap(h,vec3(0.,.34,-.02),vec3(.03,.52,-.08),.045,.02),cap(h,vec3(0.,.34,-.02),vec3(.13,.46,-.1),.045,.02)),.04);',
    cuerpo: 'd=smin(d,cap(p,vec3(0.,.90,.02),vec3(0.,1.30,.03),.17,.14),.12);d=smin(d,cap(p,vec3(0.,.78,-.3),vec3(0.,1.0,-.62),.15,.03),.12);',
    pinta: 'if(id>5.5&&id<6.5) c=mix(c,hex(0x2E2830),smoothstep(-.115,-.135,h.y)*step(.42,h.z));', pose: { hombro: [0.34, 0.90], pata: [0.15, 0.05, 0.02], hipAlta: 1 } },
  pr: { def: { PELO: H('FBD2AE'), HOCICO: H('FBD2AE'), COL_CUERPO: H('FBD2AE'), PESTANAS: '1', CEJAS: '1', RC: V(0.46, 0.46, 0.44), OJO: V(0.18, 0.0, 0.405), BOCA: V(-0.19, 0.11, 2.8), C1: H('F2B536'), C2: H('FF6FB2'), C3: H('FFB6DC'), TORSO: V(0.26, 0.45, 0.24), PIE_ID: '11.', BRAZO_R: '.095' },
    cabeza: `{float m=max(elip(h-vec3(0.,.05,-.05),vec3(.53,.52,.49)),-elip(h-vec3(.05,-.16,.40),vec3(.40,.44,.46)));m=smin(m*.85,smin(cap(a,vec3(.42,-.05,-.04),vec3(.50,-.45,.0),.16,.15),cap(a,vec3(.50,-.45,.0),vec3(.44,-.78,.06),.15,.05),.06),.06);m=smin(m,elip(h-vec3(0.,-.35,-.28),vec3(.46,.60,.20)),.08);une(r,m,10.);}${corona(0.47, 0.22)}`,
    cuerpo: 'une(r,cono(p-vec3(0.,.42,0.),.66,.20,.34,.05)-.02*sin(atan(p.x,p.z)*10.)*smoothstep(.8,.1,p.y),11.);une(r,elip(p-vec3(0.,.86,.0),vec3(.29,.17,.26)),12.);{vec3 s=vec3(abs(p.x),p.yz);une(r,length(s-vec3(.31,.93,0.))-.14,12.);}une(r,length(vec3(p.x,p.y-.80,p.z-.27))-.045,14.);',
    pose: { hombro: [0.33, 0.90], L: 0.25, pata: [0.2, 0.09, 0.22] } },
  tr: { def: objeto('2F8BE6', { ESCLERA: '1', TINTA: H('FFFFFF'), SIN_PIES: '1', OJO: V(0.17, 0.10, 0.50), OJO_R: V(0.10, 0.12), BOCA: V(-0.11, 0.15, 2.0), C1: H('EF4657'), C2: H('34343F'), C3: H('FFFFFF'), C4: H('BFE6FF'), LISO: '.6', GIRA: '.3' }),
    cabeza: 'c=cil((h-vec3(0.,-.02,.08)).xzy,.47,.46,.08);une(r,cil((h-vec3(0.,-.02,.42)).xzy,.50,.05,.03),14.);une(r,caja(h-vec3(0.,.14,-.50),vec3(.56,.62,.24),.06),10.);une(r,caja(h-vec3(0.,.80,-.48),vec3(.63,.06,.32),.05),11.);une(r,caja(a-vec3(.42,.52,-.30),vec3(.10,.13,.06),.03),13.);une(r,smin(cil(h-vec3(0.,.55,.20),.13,.17,.03),cono(h-vec3(0.,.74,.20),.13,.20,.06,.02),.03),11.);{float t=1.+.0*h.x;une(r,smin(length(h-vec3(.05,.93,.20))-.12,length(h-vec3(.20,1.05,.18))-.09,.04),12.);}une(r,caja(h-vec3(0.,-.52,-.05),vec3(.52,.07,.58),.03),11.);{vec3 w=vec3(a.x-.50,h.y+.68,abs(h.z+.02)-.32);une(r,cil(w.yxz,.22,.08,.03),11.);une(r,cil(w.yxz,.11,.095,.02),14.);}une(r,cono(h-vec3(0.,-.70,.50),.40,.26,.13,.03),14.);',
    pose: { ...poseObjeto, hombro: [0.50, 0.90], L: 0.17, giro: -0.38 } },
  gr: { def: animal('7CC23C', 'DDF0A0', '7CC23C', { CEJAS: undefined, RC: V(0.48, 0.45, 0.44), OJO: V(0.22, 0.10, 0.37), OJO_R: V(0.115, 0.135), BOCA: V(-0.16, 0.14, 2.4), TORSO: V(0.38, 0.46, 0.36), C1: H('A9DE6A'), BRAZO_R: '.09', PANO: H('F0414F') }),
    cabeza: 'une(r,min(min(cap(a,vec3(.12,.40,.08),vec3(.24,.68,.08),.024,.02),cap(a,vec3(.24,.68,.08),vec3(.48,.78,.12),.02,.018)),length(a-vec3(.50,.78,.12))-.04),8.);',
    cuerpo: 'vec3 s=vec3(abs(p.x),p.yz);d=smin(d,cap(s,vec3(.30,.32,-.06),vec3(.62,.80,-.16),.12,.075),.04);d=smin(d,cap(s,vec3(.62,.80,-.16),vec3(.72,.10,-.08),.065,.045),.02);d=smin(d,elip(s-vec3(.74,.07,.0),vec3(.08,.055,.14)),.04);une(r,elipR(s-vec3(.20,.62,-.40),vec3(.20,.50,.05),-.18),10.);' },
  dr: { def: animal('3DB463', 'FFE08A', '8FE3A0', { PANO: H('19B5A5'), C1: H('FFB03A'), C2: H('F6E7C4'), COLA: '1', BOCA: V(-0.23, 0.13, 2.4) }), colaR: '.17-.13*t',
    cabeza: 'c=smin(c,elip(a-vec3(.50,.10,-.06),vec3(.14,.09,.05)),.04);hocico(h,r,vec3(0.,-.16,.38),vec3(.25,.165,.20));une(r,smin(cap(a,vec3(.24,.36,-.02),vec3(.34,.60,-.06),.085,.05),cap(a,vec3(.34,.60,-.06),vec3(.32,.74,-.04),.05,.015),.04),11.);{float m=1e3;for(int i=0;i<4;i++){float f=float(i);m=min(m,cap(h,vec3(0.,.44-.05*f*f*.5,.12-.16*f),vec3(0.,.62-.07*f*f*.5,.06-.20*f),.085,.015));}une(r,m,10.);}',
    cuerpo: '{vec3 s=vec3(abs(p.x),p.yz);float m=elipR(s-vec3(.66,1.02,-.30),vec3(.36,.24,.035),-.6);m=max(m,-(length(s.xy-vec2(.62,.72))-.17));m=max(m,-(length(s.xy-vec2(.94,.94))-.13));une(r,m*.45,10.);une(r,cap(s,vec3(.30,.80,-.28),vec3(.90,1.28,-.30),.05,.03),1.);une(r,cap(p,vec3(.90,.66,-.34),vec3(.98,.88,-.34),.10,.01),10.);}',
    pinta: `if(id<1.5&&enCab<.5&&p.z>.1&&elip(vec3(p.x,p.y-.56,0.),vec3(.29,.34,1.))<0.) c=mix(c,hex(0xF0BC50),linea(abs(fract(p.y*7.)-.5)/7.,.010));${FOSAS(0.07, -0.09, 0.022, 2)}`, pose: { cola: colaAnimal.slice(0, 5) } },
  cr: { def: objeto('2F7BFF', { OJO: V(0.14, 0.10, 0.325), BOCA: V(-0.06, 0.10, 3), C1: H('FFFFFF'), LISO: '.25', GIRA: '.5' }),
    cabeza: 'c=cil(h-vec3(0.,-.05,0.),.34,.62,.05);c=smin(c,cono(h-vec3(0.,.72,0.),.26,.10,.17,.03),.03);',
    pinta: 'if(id<1.5&&h.y<.60){float b=smoothstep(.0,.01,.30-abs(h.y-.05));c=mix(c,vec3(1.),b);c=mix(c,hex(0x1D4FB8),linea(abs(abs(h.y-.05)-.36),.016));c=mix(c,hex(0x1D4FB8),linea(abs(abs(h.y-.05)-.42),.010));}', pose: { ...poseObjeto, hombro: [0.32, 0.85], L: 0.21, pata: [0.17, 0.11, 0.02] } },
  br: { def: { PELO: H('55B848'), HOCICO: H('55B848'), COL_CUERPO: H('B9E07E'), RC: V(0.46, 0.43, 0.43), OJO: V(0.18, 0.0, 0.395), BOCA: V(-0.16, 0.13, 2.6), TORSO: V(0.29, 0.52, 0.27), C1: H('2F8F3E'), PIERNA_R: '.14', BRAZO_R: '.10' },
    cabeza: '{float m=length(a-vec3(.50,.10,-.10))-.27;m=smin(m,length(a-vec3(.29,.38,-.04))-.29,.04);m=smin(m,length(h-vec3(0.,.52,-.06))-.29,.04);m=smin(m,length(h-vec3(0.,.15,-.36))-.36,.04);m+=.022*sin(h.x*27.)*sin(h.y*27.+1.)*sin(h.z*27.);une(r,m*.8,10.);}',
    pinta: 'if(id>9.5&&id<10.5) c=mix(c,hex(0x62C552),smoothstep(-.1,.6,-sin(h.x*27.)*sin(h.y*27.+1.)*sin(h.z*27.)));', pose: { hombro: [0.24, 0.80], L: 0.24, pata: [0.18, 0.12, 0.04] } },
  fr: { def: objeto('EF3350', { OJO: V(0.19, 0.12, 0.485), BOCA: V(-0.08, 0.12, 2.8), TINTA: H('5A1020'), C1: H('4DAF50'), C2: H('D42643'), BRAZO_ID: '11.', PIE_ID: '11.', LISO: '.4', GIRA: '.5', MEJILLA: H('FF9A8A') }),
    cabeza: 'c=smin(elip(h-vec3(0.,.13,0.),vec3(.55,.45,.50)),cap(h,vec3(0.,.02,0.),vec3(0.,-.38,0.),.43,.24),.22);{vec3 q=h-vec3(0.,.62,0.);float an=atan(q.x,q.z),k=6.2832/6.;float s=round(an/k)*k;q.xz=rot(-s)*q.xz;q.y+=.42*q.z*q.z;float m=elip(q-vec3(0.,.02,.24),vec3(.13,.045,.27))*.8;m=smin(m,cap(h,vec3(0.,.62,0.),vec3(.05,.82,0.),.05,.035),.04);une(r,m,10.);}',
    pinta: 'if(id<1.5){vec2 g=vec2(atan(h.x,h.z)*2.9,h.y*5.2);g.x+=.5*mod(floor(g.y),2.);vec2 f=(fract(g)-.5)*vec2(1.4,1.);float cara=step(.1,h.z)*step(length((h.xy-vec2(0.,.04))*vec2(.8,1.)),.27);c=mix(c,hex(0xFFDD7A),(1.-cara)*smoothstep(.13,.09,length(f)));}', pose: { ...poseObjeto, hombro: [0.44, 0.85], L: 0.2, pata: [0.17, 0.11, 0.02] } },
};

/** GLSL propio de un personaje, para poner entre base.glsl y elenco.glsl. */
export function codigo(id) {
  const f = ELENCO[id], def = { ...f.def };
  if (f.colaR) def['COLA(t)'] = `(${f.colaR})`;
  delete def.COLA;
  for (const k of ['C4', 'METAL']) if (f[k]) def[k] = H(f[k]);
  if (id === 'ar') def.C3 = H('FFFFFF');
  const antes = Object.entries(def).filter(([, v]) => v !== undefined).map(([k, v]) => `#define ${k} ${v}`).join('\n');
  const despues = `
void cabeza3d(vec3 h, vec3 a, inout float c, inout vec2 r){ ${f.cabeza || ''} }
void cuerpo3d(vec3 p, inout float d, inout vec2 r){ ${f.cuerpo || ''} }
void pinta(float id, vec3 p, vec3 h, vec3 a, float enCab, inout vec3 c){ ${f.pinta || ''} }
`;
  return [`${antes}\n`, despues];
}
