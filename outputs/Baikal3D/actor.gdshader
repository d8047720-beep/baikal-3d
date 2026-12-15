shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform sampler2D portrait:source_color,filter_linear_mipmap_anisotropic;
uniform vec3 dye;
uniform bool face;
uniform bool wool;
uniform bool jacket;
uniform bool denim;
uniform bool hands;
uniform vec3 uniform_color=vec3(0.);
uniform float complexion=0.;
uniform float stubble=0.;
uniform float age=0.;
uniform float reaction=0.;
uniform bool infected;
uniform sampler2D orm:hint_default_white,filter_linear_mipmap;
uniform sampler2D folds:hint_normal,filter_linear_mipmap;
varying vec3 pos;
varying mat3 detail_frame;
void vertex(){
 detail_frame=mat3(normalize(MODELVIEW_MATRIX[0].xyz),normalize(MODELVIEW_MATRIX[1].xyz),normalize(MODELVIEW_MATRIX[2].xyz));
 pos=VERTEX;
}
void fragment(){
 vec2 uv=vec2(pos.x+pos.z*.4,pos.y+pos.z*.69);
 float thread=texture(pat,uv*38.).r;
 float stain=texture(pat,uv*4.).r;
 float dirt=texture(pat,uv*.92).r;
 float weave=sin(uv.x*1280.+uv.y*720.)*sin(uv.y*1530.-uv.x*630.);
 float fade=1.-smoothstep(.0012,.0045,length(fwidth(uv)));
 weave*=fade;
 if(denim){
  vec3 fabric=texture(portrait,UV).rgb;
  vec3 packed=texture(orm,UV).rgb;
  float worn=dot(fabric,vec3(.30,.58,.12));
  ALBEDO=mix(vec3(.021,.026,.032),vec3(.138,.155,.16),clamp(worn*1.35,0.,1.))*(.88+.20*stain);
  if(infected)ALBEDO*=vec3(.83,.65,.56);
  ROUGHNESS=clamp(.45+.44*packed.g,.55,.95);
  AO=mix(.55,1.,packed.r);
  METALLIC=.11*packed.b;
  SPECULAR=.21;
  NORMAL_MAP=texture(folds,UV).rgb;
  NORMAL_MAP_DEPTH=.79;
 }else if(jacket){
  vec3 original=texture(portrait,UV).rgb;
  float luma=dot(original,vec3(.29,.57,.14));
  vec3 dye2=infected?vec3(.18,.143,.102):vec3(.098,.123,.119);
  if(uniform_color.r>0.)dye2=uniform_color;
  float patches=smoothstep(.57,.74,thread*.4+stain*.6);
  vec3 canvas=mix(dye2,vec3(dot(dye2,vec3(.33))),.20)*(.68+thread*.31+stain*.37+weave*.06)*clamp(luma*2.1,.29,1.66);
  if(original.r>.8&&abs(original.b-original.r)<.08)canvas*=.47;
  float stripe=1.-smoothstep(.014,.017,abs(pos.y-.928));
  if(uniform_color.r==0. && !infected && abs(pos.x)<.207 && pos.z>.156 && pos.z<.437){
   canvas=mix(canvas,pos.x>.112?vec3(.31,.078,.041):vec3(.39,.347,.24),stripe*(.74+.23*thread));
  }
  ALBEDO=canvas+patches*vec3(.027,.021,.013);
  vec3 packed=texture(orm,UV).rgb;
  ROUGHNESS=clamp(.47+.46*packed.g+.045*(thread-.5),.51,.97);
  METALLIC=.14*packed.b;
  AO=mix(1.,packed.r,.48);
  NORMAL_MAP=texture(folds,UV).rgb;
  NORMAL_MAP_DEPTH=.84;
  SPECULAR=.1;
 }else if(face){
  vec3 c=texture(portrait,UV).rgb;
  // UV anchored detail does not swim across a skinned head.
  float speck=texture(pat,UV*7.7).r;
  float blotch=texture(pat,UV*1.72).g;
  vec3 skin=c*vec3(.49,.375,.327);
  skin*=mix(vec3(.87,.86,.84),vec3(1.09,1.04,.99),complexion*.47);
  skin*=mix(vec3(.96,.945,.935),vec3(1.065,1.04,1.03),blotch);
  vec3 mapped=texture(folds,UV).rgb;
  float shadow=smoothstep(.33,.62,dot(c,vec3(.30,.55,.15)));
  float beard=stubble*(1.-shadow)*.18;
  skin*=mix(vec3(1.),vec3(.68,.75,.80),beard);
  if(infected){
   float ash=smoothstep(.2,.82,blotch);
   skin=mix(vec3(dot(c,vec3(.21,.42,.18))),c,.2)*mix(.53,.235,ash)*vec3(.86,.85,.82);
  }
  ALBEDO=skin*(.96+.08*speck);
  NORMAL_MAP=mapped;
  NORMAL_MAP_DEPTH=.48+.22*age;
  AO=mix(.78,1.,shadow);
  ROUGHNESS=clamp(.49+.12*age+.19*speck-.085*shadow,.41,.81);
  SPECULAR=.24;
  RIM=.095;
  RIM_TINT=.72;
 }else if(hands){
  ALBEDO=dye*vec3(1.12,1.06,1.03)*(.84+.19*thread+.15*stain);
  ROUGHNESS=.62+.13*stain;
  SPECULAR=.17;
 }else{
  float wear=smoothstep(.57,.84,thread*.48+stain*.52);
  ALBEDO=dye*(.28+thread*.47+stain*.59+dirt*.34+weave*.089)+vec3(.04,.023,.013)*wear;
  if(wool){
   float knit=sin(pos.x*1060.+.9*sin(pos.y*536.))*sin(pos.y*618.);
   ALBEDO*=.91+.14*knit*fade+.14*stain;
  }
  ROUGHNESS=.91;
  SPECULAR=.055;
  EMISSION=vec3(0.);
  float tilt=(thread-.5)*.24+weave*.055;
  NORMAL=normalize(NORMAL+detail_frame*(vec3(tilt,tilt*.62,0.)));
 }
 if(reaction>0.){
  // Fissures are anchored to the model as it moves.
  vec2 q=vec2(pos.x+.26*pos.z,pos.y-.24*pos.z);
  float line=abs(sin(q.x*97.+sin(q.y*48.)*1.74+thread*.75+stain));
  float branch=abs(sin(q.y*103.+q.x*82.+thread*.78));
  float splits=1.-smoothstep(.042,.195,min(line,branch+.083));
  float heat=reaction*smoothstep(.36,.64,stain* .6+thread*.4);
  ALBEDO=mix(ALBEDO,vec3(.014,.012,.017),heat);
  EMISSION=mix(EMISSION,vec3(1.,.165,.013)*splits*(1.12+.32*sin(4.5*TIME)),heat);
 }
}
