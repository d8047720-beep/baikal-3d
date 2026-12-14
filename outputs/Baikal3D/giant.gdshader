shader_type spatial;
render_mode cull_disabled;
uniform sampler2D hide_map:source_color,filter_linear_mipmap;
uniform sampler2D detail:hint_normal,filter_linear_mipmap;
uniform float pale;
float fissure(vec2 p){
 vec2 cell=floor(p);
 vec2 f=fract(p);
 vec2 best=vec2(4.);
 for(int x=-1;x<=1;x++){
  for(int y=-1;y<=1;y++){
   vec2 offset=vec2(float(x),float(y));
   vec2 r=cell+offset;
   vec2 jitter=fract(sin(vec2(dot(r,vec2(21.3,53.7)),dot(r,vec2(4.7,99.1))))*6173.);
   vec2 delta=offset+jitter-f;
   float d=dot(delta,delta);
   if(d<best.x){best.y=best.x;best.x=d;}
   else best.y=min(best.y,d);
  }
 }
 return 1.-smoothstep(.006,.039,best.y-best.x);
}
void fragment(){
 vec3 skin=texture(hide_map,UV).rgb;
 vec3 n=texture(detail,UV).rgb;
 float luma=dot(skin,vec3(.3,.57,.13));
 vec2 p=UV*36.;
 float heat=fissure(p+.073*sin(p.yx*6.)+.083*sin(p*2.7)+.18*luma);
 heat*=smoothstep(.1,.72,.44+.32*sin(p.x*1.6)+.25*cos(2.2*p.y)-.24*luma);
 float mask=smoothstep(.03,.25,luma);
 vec3 dye=mix(vec3(.40,.39,.39),vec3(.67,.69,.66),pale);
 ALBEDO=mix(skin,vec3(luma),.54)*dye;
 NORMAL_MAP=n;
 NORMAL_MAP_DEPTH=1.;
 ROUGHNESS=.52+.26*n.b;
 EMISSION=vec3(1.,.112,.008)*heat*(1.47+.71*cos(TIME*2.2+p.y*.4))*(.45+mask);
}
