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
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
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
 // Scale-aware chipped edges, water run-off and remnants of depot paint.
 vec3 d=abs(.5-abs(local));
 float dist=min(max(d.x,d.y),min(max(d.x,d.z),max(d.y,d.z)));
 float edge=1.-smoothstep(.0,.038,dist);
 vec2 steel_uv=vec2(world.x+world.z,world.y);
 float runoff=texture(pat,steel_uv*vec2(1.17,.146)).r;
 float oxide=texture(pat,steel_uv*vec2(.51,.28)).r;
 float grit2=texture(pat,steel_uv*vec2(4.5,2.38)).r;
 float flake=smoothstep(.57,.72,grit2*.42+f*.23+oxide*.21+streak*.24);
 float chips=smoothstep(.58,.68,grit2*.51+runoff*.28+dust*.21);
 float worn=smoothstep(.052,.13,max(dye.r,dye.g))*(1.-smoothstep(.33,.51,dye.b));
 vec3 base=pow(max(dye,vec3(.001)),vec3(.75))*.98;
 vec3 steel=mix(base,vec3(.065,.067,.071),worn*flake);
 steel*=.27+.68*grit+.33*runoff+.45*f;
 float pits=texture(pat,steel_uv*2.7).r;
 float erosion=smoothstep(.50,.635,.48*grit2+.27*oxide+.32*pits);
 steel=mix(steel,vec3(.043,.047,.058),worn*erosion*.87);
 steel+=vec3(.23,.193,.162)*smoothstep(.586,.702,.44*grit2+.31*pits+.25*dust);

 float rust=smoothstep(.548,.753,runoff*.42+patch*.12+grit2*.28+oxide*.21+edge*.074);
 steel=mix(steel,vec3(.22,.094,.051),rust*.66);
 steel+=chips*vec3(.115,.111,.103);
 steel=mix(steel,vec3(.38,.364,.35),edge*(.23+.46*grit2));
 steel*=1.-.49*smoothstep(.55,.74,runoff+.08*(grit-.5));
 float top=smoothstep(.21,.98,wn.y);
 float low=1.-smoothstep(.14,.81,world.y);
 float packed=smoothstep(.48,.83,.33*grit2+.19*grit+.23*oxide+.321*top+.224*low+.132*edge);
 float frost=clamp(packed+.79*low*smoothstep(.41,.72,grit2*.67+oxide*.33),0.,1.);
 vec3 ice=vec3(.306,.36,.44)*(.61+.47*grit2+.24*dust);
 ALBEDO=mix(steel,ice,frost);
 ROUGHNESS=clamp(.36+.51*grit+.21*frost,.36,.95);
 METALLIC=.23*(1.-frost);
 if(ground){
  float track=1.-smoothstep(.69,1.53,abs(world.x)+.26*(f-.5));
  float shadow=(1.-smoothstep(1.58,2.85,abs(world.x)))*smoothstep(-559.,-557.,world.z-1500.)*(1.-smoothstep(.6,2.,world.z-1500.));
  ALBEDO=ice*(.5+f*.26+patch*.29+grit*.14)*(1.-.72*track)*(1.-.82*shadow);
  METALLIC=0.;
  ROUGHNESS=.92;
 }
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(.31*vec3(grit2-.5,grit-.5,dust-.5)));
}
