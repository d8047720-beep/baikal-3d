shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform sampler2D portrait:source_color,filter_linear_mipmap_anisotropic;
uniform vec3 dye;
uniform bool face;
uniform bool wool;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
 vec2 uv=vec2(pos.x+pos.z*.4,pos.y+pos.z*.69);
 float thread=texture(pat,uv*38.).r;
 float stain=texture(pat,uv*4.).r;
 float dirt=texture(pat,uv*.92).r;
 float weave=sin(uv.x*1280.+uv.y*720.)*sin(uv.y*1530.-uv.x*630.);
 if(face){
  vec3 c=texture(portrait,UV).rgb;
  ALBEDO=c*(1.09+thread*.21);
  EMISSION=c*.42;
  ROUGHNESS=.84;
  SPECULAR=.042;
 }else{
  float wear=smoothstep(.57,.84,thread*.48+stain*.52);
  ALBEDO=dye*(.28+thread*.47+stain*.59+dirt*.34+weave*.089)+vec3(.04,.023,.013)*wear;
  ROUGHNESS=.91;
  SPECULAR=.055;
  EMISSION=dye*.023;
  float tilt=(thread-.5)*.24+weave*.055;
  NORMAL=normalize(NORMAL+vec3(tilt,tilt*.62,0.));
 }
}
