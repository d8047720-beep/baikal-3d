shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform sampler2D portrait:source_color,filter_linear_mipmap_anisotropic;
uniform vec3 dye;
uniform bool face;
uniform bool eyes;
uniform bool wool;
uniform bool jacket;
uniform bool infected;
uniform sampler2D folds:hint_normal,filter_linear_mipmap;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
 vec2 uv=vec2(pos.x+pos.z*.4,pos.y+pos.z*.69);
 float thread=texture(pat,uv*38.).r;
 float stain=texture(pat,uv*4.).r;
 float dirt=texture(pat,uv*.92).r;
 float weave=sin(uv.x*1280.+uv.y*720.)*sin(uv.y*1530.-uv.x*630.);
 if(eyes){
  vec2 q=(UV-.5)*vec2(4.95,1.58);
  float r=length(q);
  vec3 iris=infected?vec3(.18,.079,.03):vec3(.065,.046,.023);
  vec3 col=mix(iris,vec3(.218,.194,.165),smoothstep(.85,1.05,r));
  col*=.24+.76*smoothstep(.38,.57,r);
  col*=.58+.42*smoothstep(-.7,.3,q.y);
  float spec=1.-smoothstep(.045,.18,length(q+vec2(.24,.22)));
  ALBEDO=col;
  SPECULAR=.03;
  ROUGHNESS=.72;
  EMISSION=col*.38+vec3(.57,.53,.49)*spec;
 }else if(jacket){
  vec3 original=texture(portrait,UV).rgb;
  float luma=dot(original,vec3(.29,.57,.14));
  vec3 dye2=infected?vec3(.18,.143,.102):vec3(.098,.123,.119);
  float patches=smoothstep(.57,.74,thread*.4+stain*.6);
  vec3 canvas=dye2*(.48+thread*.42+stain*.42+weave*.12)*clamp(luma*2.35,.2,2.);
  if(original.r>.8&&abs(original.b-original.r)<.08)canvas*=.47;
  float stripe=1.-smoothstep(.014,.017,abs(pos.y-.928));
  if(!infected && abs(pos.x)<.207 && pos.z>.156 && pos.z<.437){
   canvas=mix(canvas,pos.x>.112?vec3(.31,.078,.041):vec3(.39,.347,.24),stripe*(.74+.23*thread));
  }
  ALBEDO=canvas+patches*vec3(.06,.046,.023);
  ROUGHNESS=.89;
  NORMAL_MAP=texture(folds,UV).rgb;
  NORMAL_MAP_DEPTH=.84;
  SPECULAR=.1;
 }else if(face){
  vec3 c=texture(portrait,UV).rgb;
  vec3 skin=mix(c,vec3(dot(c,vec3(.29,.57,.14))),infected?.58:.1);
  ALBEDO=skin*(infected?vec3(.27,.253,.255):vec3(.39,.341,.31))*(.81+thread*.29+stain*.16);
  NORMAL_MAP=texture(folds,UV).rgb;
  NORMAL_MAP_DEPTH=.45;
  vec3 local=pos-(infected?vec3(0.):vec3(-.028,1.278,.324));
  float cheek=exp(-pow(abs(abs(local.x)-.048)/.029,2.)-pow(abs(local.y+.036)/.023,2.));
  float chin=smoothstep(.053,.102,-local.y);
  float stubble=texture(pat,uv*72.).r;
  ALBEDO*=1.+.26*(thread-.5)+.19*(dirt-.5);
  ALBEDO*=mix(vec3(1.),vec3(1.04,.91,.89),cheek*(.48+stain));
  ALBEDO*=1.-chin*(.18+.36*smoothstep(.44,.67,stubble));
  ALBEDO*=1.-.26*cheek*smoothstep(.62,.75,thread);
  EMISSION=c*.012;
  ROUGHNESS=.84;
  SPECULAR=.042;
 }else{
  float wear=smoothstep(.57,.84,thread*.48+stain*.52);
  ALBEDO=dye*(.28+thread*.47+stain*.59+dirt*.34+weave*.089)+vec3(.04,.023,.013)*wear;
  if(wool){
   float knit=sin(pos.x*1060.+.9*sin(pos.y*536.))*sin(pos.y*618.);
   ALBEDO*=.91+.25*knit+.19*stain;
  }
  ROUGHNESS=.91;
  SPECULAR=.055;
  EMISSION=dye*.023;
  float tilt=(thread-.5)*.24+weave*.055;
  NORMAL=normalize(NORMAL+vec3(tilt,tilt*.62,0.));
 }
}
