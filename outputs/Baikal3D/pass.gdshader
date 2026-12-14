shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform float run;
uniform float pulse;

float seed(float id){return fract(sin(id*63.149)*1748.923);}
float spruce(vec2 p,float dx){
 float k=floor(p.x);
 float h=.42+.55*seed(k+dx);
 float v=p.y/h;
 float b=abs(fract(p.x)-.5-.07*sin(5.*v+k));
 float twig=texture(pat,vec2(p.x*1.1,v*6.)).r;
 float width=(1.-v)*(.19+.25*fract(v*7.+k)+twig*.31)+.052*twig;
 return (1.-smoothstep(width-.044,width+.044,b))*(1.-smoothstep(.93,1.,v));
}
void fragment(){
 vec2 uv=UV;
 vec2 p=vec2(uv.x,1.-uv.y);
 float wind=run*.006;
 float n=texture(pat,vec2(p.x*1.3+wind,p.y*2.7)).r;
 float wisps=texture(pat,vec2(p.x*4.+wind,p.y*12.)).r;
 float f=texture(pat,uv*vec2(13.,6.)).r;
 float ice=texture(pat,uv*vec2(65.,31.)).r;
 float horizon=.47+.12*n;
 vec3 sky=mix(vec3(.073,.151,.22),vec3(.67,.61,.52),1.-smoothstep(.15,.83,p.y));
 sky+=vec3(.117,.158,.20)*(n+.42*wisps-.64);
 sky+=vec3(.64,.237,.083)*exp(-length((p-vec2(.68,.46))*vec2(5.,9.)));
 for(int i=0;i<3;i++){
  float j=float(i);
  float x=p.x+run*(.0017+j*.002);
  float ridge=texture(pat,vec2(x*1.45, .132+j*.35)).r*.43+texture(pat,vec2(x*8.,j*.261)).r*.052;
  float mountain=.31+ridge-j*.073;
  float snow=smoothstep(.04,.16,wisps*.163+f*.08-(mountain-p.y));
  vec3 hill=mix(vec3(.109,.192,.253),vec3(.292,.389,.484),snow)*(1.12-.29*j);
  sky=mix(sky,hill,1.-smoothstep(mountain-.004,mountain+.006,p.y));
 }
 for(int i=0;i<3;i++){
  float j=float(i);
  float x=p.x+run*(.013+.049*j);
  float trees=spruce(vec2(x*(61.-24.*j),(p.y-.227+j*.03)*(.9/(.067+j*j*.048))),j*51.);
  sky=mix(sky,mix(vec3(.081,.144,.19),vec3(.006,.021,.036),j*.49),trees*.94);
 }
 float x=fract(p.x*.64+run*.21);
 float wire=abs(p.y-.747+.12*sin(x*3.14159));
 float pole=1.-smoothstep(.003,.005,abs(x-.012));
 sky*=1.-.7*max(pole*(1.-smoothstep(.784,.788,p.y)),1.-smoothstep(.0008,.003,wire));
 for(int i=0;i<3;i++){
  float j=float(i);
  vec2 q=vec2((uv.x+run*(.18+.061*j))*1.94,uv.y-run*.139-uv.x*.27);
  float flake=smoothstep(.695,.855,texture(pat,q*vec2(6.+j,31.+11.*j)).r);
  sky+=vec3(.44,.55,.63)*flake*(.38+.3*j);
 }
 vec2 rim=min(uv,1.-uv)*vec2(1.86,1.);
 float frost=1.-smoothstep(.064,.285,min(rim.x,rim.y)+n*.186-f*.14-ice*.043);
 sky=mix(sky,vec3(.45,.554,.611)*(.5+f*.65+ice*.16),frost*.86);
 float drop=texture(pat,uv*vec2(103.,4.)).r;
 sky*=.84+.13*ice+.12*drop;
 vec2 d=(uv-vec2(.899,.85))*vec2(1.9,1.);
 sky+=vec3(1.,.352,.07)*pulse*exp(-length(d)*9.);
 ALBEDO=vec3(.11,.29,.45)*dot(sky,vec3(.28,.55,.17))*pulse;
}
