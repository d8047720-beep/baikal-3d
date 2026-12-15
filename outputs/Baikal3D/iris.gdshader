shader_type spatial;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(.34,.26,.18);

void fragment(){
 vec2 center=UV.x<.50?vec2(.294,.69945):vec2(.705,.2982);
 vec2 p=(UV-center)/vec2(.107,.1038);
 float r=length(p);
 vec3 grain=texture(pigment,UV).rgb;
 float luma=dot(grain,vec3(.24,.68,.08));
 float aa=clamp(fwidth(r),.014,.18);
 float pupil=smoothstep(.46-aa,.46+aa,r);
 float limbus=1.-.62*smoothstep(.76-aa,.96+aa,r);
 vec3 fibres=tint*(.36+.68*luma)*limbus;
 ALBEDO=mix(vec3(.002,.003,.004),fibres,pupil);
 ROUGHNESS=.29;
 SPECULAR=.27;
}
