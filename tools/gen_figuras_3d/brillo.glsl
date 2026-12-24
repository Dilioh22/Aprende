// Luz común: piel suave, brillo, sombra y oscurecido en los rincones.
vec3 normal(vec3 p){
  vec3 n=vec3(0.);
  for(int i=min(int(uRes.x),0);i<4;i++){ vec3 e=.5773*(2.*vec3(float(((i+3)>>1)&1),float((i>>1)&1),float(i&1))-1.); n+=e*mapa(p+e*.0025).x; }
  return normalize(n);
}
float sombra(vec3 o, vec3 l){
  float r=1., t=.03;
  for(int i=min(int(uRes.x),0);i<28;i++){ float d=mapa(o+l*t).x; r=min(r,.5+.5*d/(.11*t)); if(r<0.||t>2.5)break; t+=clamp(d,.02,.18); }
  r=max(r,0.); return r*r*(3.-2.*r);
}
float oclusion(vec3 p, vec3 n){
  float o=0., s=1.;
  for(int i=min(int(uRes.x),0);i<5;i++){ float t=.02+.075*float(i); o+=(t-mapa(p+n*t).x)*s; s*=.72; }
  return clamp(1.-1.7*o,0.,1.);
}
const vec3 LUZ=vec3(-.39644,.68476,.61268);
/// Color final de un punto: `br` es cuánto brilla y `fe` cuánta felpa tiene.
vec3 ilumina(vec3 p, vec3 rd, vec3 al, float br, float fe){
  vec3 n=normal(p), v=-rd, H=normalize(LUZ+v);
  float nl=dot(n,LUZ), so=sombra(p+n*.012,LUZ), oc=oclusion(p,n), nv=clamp(dot(n,v),0.,1.);
  float dif=clamp(nl*.8+.2,0.,1.)*mix(.25,1.,so);
  vec3 c=al*dif*vec3(1.75,1.62,1.45);
  c+=al*oc*mix(vec3(.42,.34,.33),vec3(.60,.68,.82),.5+.5*n.y);
  c+=al*al*.22*oc*(1.-so*clamp(nl,0.,1.));                       // luz que atraviesa la felpa
  c+=al*fe*pow(1.-nv,2.6)*.75*(.35+.65*oc);                       // felpa en los bordes
  c+=vec3(1.,.95,.9)*pow(clamp(dot(n,normalize(vec3(.8,.5,-.6))),0.,1.),2.)*.22*oc;
  float e=pow(clamp(dot(n,H),0.,1.),mix(18.,110.,br));
  c+=vec3(1.)*e*br*so*.9;
  c+=vec3(.8,.9,1.)*br*.35*pow(1.-nv,4.);
  return c;
}
vec3 revela(vec3 c){
  c=c/(1.+c*.22)*1.02;
  c=pow(clamp(c,0.,1.),vec3(1./2.2));
  float g=dot(c,vec3(.3,.59,.11)); return clamp(mix(vec3(g),c,1.10),0.,1.);
}
