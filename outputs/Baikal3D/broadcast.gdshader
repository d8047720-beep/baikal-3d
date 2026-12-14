shader_type canvas_item;
uniform sampler2D scene_tex:hint_screen_texture,filter_linear;
uniform float elapsed;
uniform float glitch;
uniform float flame;
uniform float slide;
uniform float fade;
uniform vec3 tint;
float hash(vec2 p){return fract(sin(dot(mod(p,300.),vec2(57.7,143.84)))*25843.12);}
float field(vec2 p){
 vec2 a=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+1.),f.x),f.y);
}
void fragment(){
 vec2 uv=SCREEN_UV;
 float n=hash(floor(uv*vec2(960.,540.))+floor(elapsed*35.));
 uv.x+=glitch*.11*(hash(vec2(floor(uv.y*26.),floor(elapsed*19.)))-.5);
 float l=field(uv*vec2(5.,12.)+vec2(elapsed*.23,elapsed*1.6));
 float m=field(uv*vec2(24.,17.)+vec2(l,elapsed*3.4));
 vec3 c=texture(scene_tex,uv).rgb;
 c.r=texture(scene_tex,uv+vec2(.0016,0)).r;
 if(slide==1.){
  vec2 p=(uv-.5)*vec2(1.78,1.);
  vec2 q=p*7.+.15*sin(p.yx*12.+elapsed)+vec2(elapsed*.33,elapsed*.16);
  float dist=2.;
  for(int x=-1;x<=1;x++){
   for(int y=-1;y<=1;y++){
    vec2 k=vec2(float(x),float(y));
    float a=hash(floor(q)+k);
    vec2 r=fract(q)-k-.5-.27*vec2(sin(a*70.+elapsed),cos(a*20.));
    dist=min(dist,length(r)*(.84+.4*a));
   }
  }
  float ring=exp(-abs(dist-.276)*42.);
  c=vec3(.11,.46,.54)*(.26+ring+.24*m+.4*l)+vec3(.99,.31,.09)*(1.-smoothstep(.035,.19,dist))*m;
  c*=1.-smoothstep(.44,.49,length(p));
 }else{
  c=mix(c,vec3(dot(c,vec3(.28,.61,.11))),.52)*tint;
 }
 float f=flame*smoothstep(.35,.68,l*.42+m*.26+uv.y*.63-.16)*smoothstep(.22,.6,uv.y);
 c+=vec3(1.,.207,.024)*f+vec3(1.,.57,.14)*smoothstep(.72,1.,f);
 c*=1.-.7*dot(uv-.5,uv-.5);
 c+=.07*(n-.5)+.34*glitch*(n-.23);
 c*=.93+.07*sin(uv.y*1930.);
 COLOR=vec4(c*fade,1.);
}
