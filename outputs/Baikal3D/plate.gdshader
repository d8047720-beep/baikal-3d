shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
varying vec3 position;
varying vec3 tint;
varying vec3 coords;
void vertex(){
 position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 coords=VERTEX;
 tint=COLOR.rgb;
}
void fragment(){
 vec2 u=vec2(position.x+position.z*.86,position.y+position.z*.21);
 float grain=texture(pat,u*12.).r;
 float oil=texture(pat,u*vec2(1.42,.34)).r;
 float scale=texture(pat,u*3.1).r;
 vec3 dist=.5-abs(coords);
 float edge=1.-smoothstep(.0,.034,min(max(dist.x,dist.y),min(max(dist.y,dist.z),max(dist.x,dist.z))));
 vec3 steel=tint*(.62+grain*.51+scale*.37);
 steel=mix(steel,vec3(.217,.094,.048),smoothstep(.61,.86,.51*oil+.49*scale)*.67);
 ALBEDO=mix(steel,vec3(.35,.323,.27),edge*smoothstep(.35,.71,grain)*.66);
 METALLIC=.28;
 ROUGHNESS=.49+.35*grain;
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(vec3(grain-.5,scale-.5,.0)*.16));
}
