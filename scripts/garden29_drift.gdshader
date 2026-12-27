shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D granite: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ice: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D seam: hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 n;
varying vec3 bed;
varying float lip;
void vertex(){
	p=VERTEX;
	n=NORMAL;
	bed=INSTANCE_CUSTOM.rgb;
	lip=clamp((VERTEX.y-MODEL_MATRIX[3].y)*1.34,.0,1.);
}
void fragment(){
	vec3 up=normalize(n);
	vec2 rock=p.xz+vec2(.46,.83)*p.y;
	vec3 granite_chip=texture(granite,rock*.496).rgb;
	vec2 cut=texture(seam,rock*.443).xy-.5;
	vec3 powder=texture(ice,rock*.381).rgb*vec3(.71,.79,.87);
	float flake=texture(ice,p.xz*.091+p.y*.18).g;
	vec3 lichen=texture(moss,p.xz*.27).rgb;
	float skin=bed.g*smoothstep(.14,.68,up.y+.64*(flake-.37)+.68*cut.y);
	vec3 quarry=mix(vec3(.56,.683,.71),vec3(.883,.421,.226),bed.r);
	vec3 body=granite_chip*quarry;
	body=mix(body,lichen*vec3(.46,.648,.36),.38*bed.b);
	body=mix(body,vec3(.037,.237,.393)*(.67+.63*granite_chip.b),smoothstep(.76,1.,bed.g)*.62);
	float load=clamp(skin*(.91+.19*climate.z),.0,.973);
	ALBEDO=mix(body*(.66+.34*lip),powder,load);
	ROUGHNESS=mix(.696-.276*climate.y,.817,load);
	SPECULAR=.206;
	up=normalize(up+vec3(cut.x,.16*cut.y,cut.y)*mix(.73,.24,load));
	NORMAL=mat3(VIEW_MATRIX)*up;
}
