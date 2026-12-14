shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat : repeat_enable,filter_linear_mipmap;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic;
uniform float breathing=0.;
uniform float tea=0.;
uniform float on=1.;
varying vec3 p;
varying vec3 tint;
varying float id;
varying vec3 world_n;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 tint=COLOR.rgb;
 id=floor(COLOR.a*32.+.5);
 if(abs(id-2.)<.1){
  vec3 d=(p-vec3(1.145,.84,1.84))*vec3(3.9,3.8,2.1);
  VERTEX.y+=breathing*exp(-dot(d,d));
 }
}
vec3 sheet(vec2 q,vec2 offset){
 vec2 cell=abs(fract(q*.5)*2.-1.);
 // Limit the footprint to the gutter between the four atlas regions.
 vec2 dx=dFdx(q)*.481,dy=dFdy(q)*.481;
 float scale=min(1.,.008/max(.000001,max(length(dx),length(dy))));
 return textureGrad(atlas,offset+.009+cell*.481,dx*scale,dy*scale).rgb;
}
void fragment(){
 vec3 N=abs(normalize(world_n));
 vec2 q=N.y>.68?p.zx:(N.x>N.z?p.zy:p.xy);
 float n=texture(pat,q*.84).r;
 float grit=texture(pat,q*9.).r;
 float mask=texture(pat,q*vec2(4.,.43)).r;
 float rough=.64;
 float met=.06;
 vec3 c=tint;
 vec3 emit=vec3(0.);
 float bump=grit*.13;
 if(id<.5){
  vec3 a=sheet(q*.91,vec2(0));
  float rust=smoothstep(.011,.09,a.r-a.g);
  c=mix(tint*(.35+6.6*a.g),a*.79,rust);
  rough=.49+.31*grit;
  bump+=a.g*.88;
 }else if(id<1.5){
  vec3 a=sheet(q*vec2(.55,1.3),vec2(.5,0));
  c=tint*(.45+5.25*a.g);
  bump+=a.g;
 }else if(id<2.5){
  vec3 a=sheet(UV*vec2(1.05,1.75),vec2(0,.5));
  c=a*tint*1.52;
  rough=.94;
  bump+=a.r*.65;
 }else if(id<3.5){
  vec3 a=sheet(q*.7,vec2(.5));
  float v=a.g*7.;
  c=tint*(.34+v);
  rough=clamp(.19+v*.34+.25*n,.2,.77);
  met=.29;
  bump+=a.g;
 }else if(id<4.5){
  c*=.39+grit*.68+.51*n;
  rough=.25+grit*.3;
  met=.56;
 }else if(id<5.5){
  c*=.68+grit*.64;
  rough=.91;
 }else if(id<6.5){
  emit=c*tea*3.4;
  c*=.15;
 }else if(id<7.5){
  emit=c*on*1.75;
  c*=.2;
 }else if(id<8.5){
  c*=.5+.7*mask;
  rough=.3+.3*grit;
 }else if(id<9.5){
  c=tint*(.76+grit*.39);
  rough=.85;
  bump*=.19;
 }else if(id<10.5){
  emit=tint*on*(.45+n*.55);
  c*=.13;
 }else{
  c*=.62+grit*.5;
  rough=.33;
 }
 vec3 vx=dFdx(VERTEX),vy=dFdy(VERTEX);
 vec3 a1=cross(vy,NORMAL),a2=cross(NORMAL,vx);
 float det=dot(vx,a1);
 vec3 grad=sign(det)*(dFdx(bump)*a1+dFdy(bump)*a2);
 NORMAL=normalize(max(abs(det),.00000001)*NORMAL-.00084*grad);
 float floorEdge=mix(.43,1.,smoothstep(.0,.32,p.y));
 float aisle=1.-smoothstep(.28,.92,abs(p.x));
 float upper=smoothstep(2.24,2.77,p.y);
 float ao=floorEdge*(.64+.36*aisle)*(1.-upper*.6);
 if(id>2.5&&id<3.5&&abs(p.y)<.06)ao=(.24+.76*aisle);
 c*=ao*(.88+.24*n);
 ALBEDO=c;
 METALLIC=met;
 ROUGHNESS=rough;
 EMISSION=emit+c*on*vec3(.029,.039,.048);
}
