shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform float run;
uniform float heat;
void fragment(){
 vec2 uv=UV;
 vec2 p=uv*vec2(1.63,1.);
 float mist=texture(pat,p*3.).r;
 float grit=texture(pat,p*114.).r;
 float ice=texture(pat,p*24.).r;
 float drip=texture(pat,p*vec2(86.,3.)+mist*.014).r;
 float clear=length((p-vec2(.613,.56))*vec2(.87,1.));
 float frost=smoothstep(.12,.39,clear+.34*(mist-.48)+.32*(ice-.54)+.22*(grit-.5));
 float wet=smoothstep(.6,.81,drip+grit*.12);
 float steam=(1.-smoothstep(.0,.13,length(p-vec2(.613,.616))+.067*(mist-.5)))*(.52+.39*cos(run*2.1));
 vec3 tint=mix(vec3(.18,.32,.41),vec3(.7,.08,.019)*heat,smoothstep(.57,.98,p.x));
 float scratches=0.;
 for(int i=0;i<5;i++){
  float k=float(i);
  float x=.439+.016*k+.023*sin(p.y*6.+k*.13)+.003*ice;
  float y=.43+.027*k;
  scratches+= (1.-smoothstep(.0001,.0017,abs(p.x-x)))*smoothstep(y,y+.07,p.y)*(1.-smoothstep(.65,.72,p.y));
 }
 float blood=0.;
 for(int i=0;i<4;i++){
  float k=float(i);
  float x=.73+.021*k+.043*sin(p.y*6.2)+.007*mist;
  float y=.426+.027*k;
  float trail=smoothstep(y-.06,y+.06,p.y)*(1.-smoothstep(.657-.025*k,.74-.02*k,p.y));
  blood+=trail*(1.-smoothstep(.001,.012,abs(p.x-x)+.007*grit));
 }
 ALBEDO=tint*(.16+.75*ice+.35*grit);
 ALBEDO=mix(ALBEDO,vec3(.17,.006,.003)*heat,blood);
 ALBEDO+=vec3(.31,.41,.54)*scratches;
 ALPHA=clamp(scratches*.51+blood*.85+.022+wet*.17+.62*frost+.22*steam+.09*smoothstep(.62,.85,grit),0.,.85);
}
