
void main(){
  vec2 uv = (gl_FragCoord.xy-.5*uRes)/uRes.y; // -.5 a .5
  // Encuadre: 2.75 unidades de alto, con el suelo cerca del borde inferior.
  vec3 ro=vec3(0.,1.75,9.), ta=vec3(0.,1.235,0.);
  vec3 f=normalize(ta-ro), r=normalize(cross(f,vec3(0.,1.,0.))), u=cross(r,f);
  vec3 rd=normalize(f*length(ta-ro)+(uv.x*r+uv.y*u)*2.75);
  float t=7., id=0.; bool toca=false;
  for(int i=min(int(uRes.x),0);i<110;i++){
    vec2 m=mapa(ro+rd*t); if(m.x<.0012){toca=true;id=m.y;break;}
    t+=m.x*.78; if(t>11.)break;
  }
  if(!toca){
    float ts=-ro.y/rd.y; vec3 s=ro+rd*ts;
    float alt=max(uRaiz.y,0.);
    float k=length((s.xz-vec2(uRaiz.x,.06))/vec2(.66,.52)*(1.+alt*.8));
    float al=.34*(1.-smoothstep(.45,1.12,k))/(1.+alt*3.);
    salida=vec4(vec3(.16,.12,.22)*al,al); return;
  }
  vec3 p=ro+rd*t; float br,fe; vec3 al=color(p,id,br,fe);
  salida=vec4(revela(ilumina(p,rd,al,br,fe)),1.);
}
