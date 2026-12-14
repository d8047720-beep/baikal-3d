shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform sampler2D portrait:source_color,filter_linear_mipmap_anisotropic;
uniform vec3 dye;
uniform bool face;
uniform bool wool;
uniform bool jacket;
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
 if(jacket){
  vec3 original=texture(portrait,UV).rgb;
  float luma=dot(original,vec3(.29,.57,.14));
  vec3 dye2=infected?vec3(.18,.143,.102):vec3(.098,.123,.119);
  if(uniform_color.r>0.)dye2=uniform_color;
  float patches=smoothstep(.57,.74,thread*.4+stain*.6);
  vec3 canvas=dye2*(.48+thread*.42+stain*.42+weave*.12)*clamp(luma*2.35,.2,2.);
  if(original.r>.8&&abs(original.b-original.r)<.08)canvas*=.47;
  float stripe=1.-smoothstep(.014,.017,abs(pos.y-.928));
  if(uniform_color.r==0. && !infected && abs(pos.x)<.207 && pos.z>.156 && pos.z<.437){
   canvas=mix(canvas,pos.x>.112?vec3(.31,.078,.041):vec3(.39,.347,.24),stripe*(.74+.23*thread));
  }
  ALBEDO=canvas+patches*vec3(.06,.046,.023);
  vec3 packed=texture(orm,UV).rgb;
  ROUGHNESS=clamp(.47+.46*packed.g+.045*(thread-.5),.51,.97);
  METALLIC=.14*packed.b;
  AO=mix(1.,packed.r,.48);
  NORMAL_MAP=texture(folds,UV).rgb;
  NORMAL_MAP_DEPTH=.84;
  SPECULAR=.1;
 }else if(face){
  vec3 c=texture(portrait,UV).rgb;
  vec3 skin=c*vec3(.432,.304,.251);
  float cheeks=smoothstep(.021,.066,abs(pos.x+.028))*(1.-smoothstep(.028,.071,abs(pos.y-1.255)));
  float beard=(1.-smoothstep(1.195,1.235+abs(pos.x+.028)*.35,pos.y))*stubble;
  skin*=vec3(1.+.041*complexion,.96+.04*complexion,.91+.074*complexion);
  skin*=mix(vec3(1.),vec3(1.19,.87,.85),cheeks*(.48+.21*complexion));
  skin=mix(skin,skin*vec3(.39,.46,.54),beard*(.62+thread*.63));
  if(age>0.){
   float creases=smoothstep(.82,.99,sin(pos.y*675.+2.4*sin(pos.x*39.)+thread*2.));
   float forehead=smoothstep(1.285,1.31,pos.y);
   skin*=1.-age*(.13*thread+.20*creases*forehead+.12*dirt);
  }
  if(infected){
   float ash=smoothstep(.22,.85,stain*.2+dirt*.8);
   skin=mix(vec3(dot(c,vec3(.21,.42,.18))),c,.2)*mix(.68,.30,ash)*vec3(.95,.83,.72);
  }
  ALBEDO=skin*(.79+thread*.19+stain*.16);
  NORMAL_MAP=texture(folds,UV).rgb;
  NORMAL_MAP_DEPTH=.32;
  EMISSION=skin*.134;
  ROUGHNESS=.62;
  SPECULAR=.135;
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
