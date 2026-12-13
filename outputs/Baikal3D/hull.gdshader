shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform bool ground=false;
varying vec3 world;
varying vec3 dye;
varying vec3 local;
varying vec3 wn;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 if(ground){
  float bank=exp(-pow(abs(abs(world.x)-1.81)*1.85,2.));
  vec2 st=world.xz;
  float f=textureLod(pat,st*.154,0.).r;
  float grit=textureLod(pat,st*1.35,0.).r;
  float snow=bank*(.085+.26*f+.07*grit)+smoothstep(1.26,3.7,abs(world.x))*(1.-smoothstep(4.,5.96,abs(world.x)))*(.123*f+.023*grit);
  VERTEX.y+=snow;
  world.y+=snow;
 }
 wn=normalize(mat3(MODEL_MATRIX)*NORMAL);
 dye=COLOR.rgb;
 local=VERTEX;
}
void fragment(){
 vec2 uv=vec2(world.x+world.z*.81,world.y+world.z*.187-world.x*.13);
 if(ground)uv=world.xz*vec2(.7,.44);
 float f=texture(pat,uv*.74).r;
 float grit=texture(pat,uv*8.6).r;
 float streak=texture(pat,uv*vec2(3.2,.21)).r;
 float patch=texture(pat,uv*.18).r;
 float dust=texture(pat,uv*25.).r;
 float snow=smoothstep(.55,.78,.22*grit+.29*f+.23*patch+.31*max(wn.y,0.)+.19*(1.-smoothstep(.0,.68,world.y)));
 vec3 d=.5-abs(local);
 float edge=1.-smoothstep(.0,.023,min(max(d.x,d.y),min(max(d.x,d.z),max(d.y,d.z))));
 vec3 paint=dye*(.18+.68*grit+.61*streak+.48*f);
 float chips=smoothstep(.62,.81,.41*grit+.26*streak+.33*dust);
 paint+=vec3(.17,.143,.123)*chips;
 paint*=.86+.25*patch;
 float rust=smoothstep(.57,.74,streak*.32+patch*.26+grit*.28+f*.23);
 paint=mix(paint,vec3(.29,.119,.052),rust*.66);
 paint=mix(paint,vec3(.4,.414,.43),edge*(.11+.53*grit));
 vec3 ice=vec3(.36,.43,.57)*(.74+.32*dust);
 ALBEDO=mix(paint,ice,snow*.74);
 ROUGHNESS=.49+grit*.32+snow*.16;
 METALLIC=.28*(1.-snow);
 if(ground){
  float track=1.-smoothstep(.69,1.53,abs(world.x)+.26*(f-.5));
  float shadow=(1.-smoothstep(1.58,2.85,abs(world.x)))*smoothstep(-559.,-557.,world.z-1500.)*(1.-smoothstep(.6,2.,world.z-1500.));
  ALBEDO=ice*(.5+f*.26+patch*.29+grit*.14)*(1.-.72*track)*(1.-.82*shadow);
  METALLIC=0.;
  ROUGHNESS=.92;
 }
 NORMAL=normalize(NORMAL+.142*vec3(grit-.5,f-.5,dust-.5));
}
