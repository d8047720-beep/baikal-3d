shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat : repeat_enable,filter_linear_mipmap;
uniform mat4 station_from_world;
uniform bool snow;
uniform bool wood;
uniform bool brass;
varying vec3 local;
varying vec3 tint;
varying vec3 pos;
varying vec3 up;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 pos=(station_from_world*vec4(p,1.)).xyz;
 up=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 local=VERTEX;
 tint=COLOR.rgb;
}
void fragment(){
 vec2 uv=vec2(pos.x-.47*pos.z+.037*pos.y,pos.y+.624*pos.z-.16*pos.x);
 if(snow) uv=pos.xz*.54;
 if(wood) uv*=vec2(.5,5.);
 float f=texture(pat,uv*.39).r;
 float grit=texture(pat,uv*8.6).r;
 float flakes=texture(pat,uv*22.).r;
 float stain=texture(pat,uv*vec2(2.6,.24)).r;
 float wear=smoothstep(.57,.78,f*.37+grit*.32+stain*.37);
 vec3 h=.5-abs(local);
 float edge=1.-smoothstep(.0,.032,min(max(h.x,h.y),min(max(h.y,h.z),max(h.x,h.z))));
 vec3 c=tint*(.48+.38*f+.38*grit+.29*flakes);
 float near_floor=1.-smoothstep(.0,1.08,pos.y);
 if(snow){
  // Packed lane between the train and the main doors, with windblown banks at its edges.
  float lane=abs(pos.x+.23*pos.z+.9*f-.5);
  float trampled=1.-smoothstep(.41,2.2,lane+grit+stain-.75);
  float bands=1.-smoothstep(.35,1.7,abs(pos.z-10.86)+grit-.26);
  float slush=smoothstep(.24,.84,stain*.17+grit*.38+f*.42+.21*flakes);
  float drift=1.-smoothstep(0.,2.85,min(abs(pos.z-.37),abs(14.86-pos.z)));
  c=mix(c*.63,vec3(.47,.54,.63)*(.39+.91*grit),clamp(.17+slush+drift*.55-.68*max(trampled,bands),0.,1.));
  ROUGHNESS=.28+.64*grit;
  METALLIC=.075;
 }else{
  c=mix(c,wood?vec3(.084,.038,.016):vec3(.109,.067,.041),wear*.43);
  c*=1.-near_floor*(.21+.32*stain);
  if(wood)c*=.65+.43*stain+.15*sin(uv.y*31.+4.*grit);
  c+=vec3(.16,.129,.072)*edge*smoothstep(.38,.72,grit)*.58;
  ROUGHNESS=brass?.28+.32*grit:.63+.29*grit;
  METALLIC=brass?.66:.053;
 }
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(.14*vec3(grit-.5,flakes-.5,f-.5)));
 if(pos.z<-.5 && pos.y<5.9 && !snow){
  c*=1.33;
  EMISSION=c*.037;
 }
 ALBEDO=c;
}
