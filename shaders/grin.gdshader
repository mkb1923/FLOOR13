shader_type spatial;
render_mode cull_disabled;
uniform float gape=0.;
uniform float exposure=0.;
uniform float shade=0.;
uniform vec2 stare;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
varying vec3 bind_pos;
varying float kind;
void vertex(){
 bind_pos=VERTEX;
 kind=UV.y;
 float drop=gape*COLOR.a;
 VERTEX.y-=.063*drop;
 VERTEX.z-=.012*drop;
 VERTEX.x+=.003*sin(TIME*52.)*drop;
 VERTEX.xy+=UV.x*stare;
 if(kind>2.5){
  float tip=clamp(-VERTEX.y*4.,0.,1.);
  VERTEX.x+=tip*(.008*sin(TIME*4.+VERTEX.z*63.)+.029*gape);
  VERTEX.z+=tip*.021*gape;
 }
 vec4 clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
 if(exposure>.1){clip.z=clip.z*.16+clip.w*.84;}
 POSITION=clip;
}
void fragment(){
 vec3 n=normalize(NORMAL);
 if(!FRONT_FACING)n=-n;
 vec2 uv=bind_pos.xy+bind_pos.z*vec2(.23,.34);
 float broad=texture(grain,uv*4.5).r;
 float pores=texture(grain,uv*38.).r;
 float vessel=1.-smoothstep(.0,.029,abs(broad+.081*pores-.526));
 vec3 al=COLOR.rgb*(.58+.59*broad+.19*pores);
 if(kind<.5)al*=vec3(1.,.79,.75)+vec3(.0,.14,.14)*(1.-vessel);
 if(kind>2.5)al*=.37+pores;
 float key=.14+.85*max(0.,dot(n,normalize(vec3(-.42,.78,.44))));
 ALBEDO=al*(1.-shade)*(1.-exposure*.81);
 EMISSION=al*(exposure*key*1.24+(kind>1.5&&kind<2.5?.49:.0))*(1.-shade);
 ROUGHNESS=kind<.5?.41+pores*.37:.22;
 SPECULAR=kind<.5?.26:.48;
}
