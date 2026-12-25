void main(){
  vec2 uv=(gl_FragCoord.xy-.5*uRes)/uRes.y;
  vec3 ro=CAM, f=normalize(MIRA-ro), r=normalize(cross(f,vec3(0.,1.,0.))), u=cross(r,f);
  vec3 rd=normalize(f*length(MIRA-ro)+(uv.x*r+uv.y*u)*ALTO);
  vec3 final; float t=length(ro)*.35, id=0.; bool toca=false;
  for(int i=min(int(uRes.x),0);i<150;i++){
    vec2 m=mapa(ro+rd*t); if(m.x<.0004*t){toca=true;id=m.y;break;}
    t+=m.x*.8; if(t>TMAX)break;
  }
#ifdef SIN_FONDO
  if(!toca){ salida=vec4(0.); return; }
#endif
  if(!toca){
    vec3 c=fondo(uv,rd);
#ifdef MESA
    // Sombra sobre la mesa, en y=0.
    float ts=-ro.y/rd.y; vec3 s=ro+rd*ts;
    if(rd.y<0.&&ts<14.){
      float so=mix(sombra(s+vec3(0.,.01,0.),LUZ),1.,.25), oc=oclusion(s,vec3(0.,1.,0.));
      c*=mix(vec3(1.),mix(vec3(.62,.55,.52),vec3(1.),so)*mix(.72,1.,oc),smoothstep(14.,11.,ts));
    }
#endif
    final=pow(clamp(c,0.,1.),vec3(1./2.2));
  } else {
  vec3 p=ro+rd*t; float br=.3, fe=.5; vec3 al=id>=0.?hex(int(id)):vec3(1.);
  pinta(p,id,al,br,fe);
  vec3 c=revela(ilumina(p,rd,al,br,fe));
#ifdef NIEBLA
  c=mix(c,NIEBLA,smoothstep(15.,TMAX,t)*.75);
#endif
  final=c;
  }
#ifdef VIDRIO
  float tv=5.; bool v=false;
  for(int i=min(int(uRes.x),0);i<90;i++){ float d=vidrio(ro+rd*tv); if(d<.002){v=true;break;} tv+=d*.8; if(tv>12.)break; }
  if(v&&(!toca||tv<t)){
    vec3 p=ro+rd*tv, n=vec3(0.);
    for(int i=min(int(uRes.x),0);i<4;i++){ vec3 e=.5773*(2.*vec3(float(((i+3)>>1)&1),float((i>>1)&1),float(i&1))-1.); n+=e*vidrio(p+e*.003); }
    n=normalize(n); float nv=clamp(-dot(n,rd),0.,1.);
    final=mix(final,mix(vec3(.80,.94,1.),vec3(.45,.72,.90),pow(1.-nv,3.)),.10+.62*pow(1.-nv,2.));
    final=mix(final,vec3(1.),.9*smoothstep(.955,.985,dot(n,normalize(LUZ-rd))));
  }
#endif
  salida=vec4(final,1.);
}
