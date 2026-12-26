shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D sprig : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 first : source_color;
uniform vec3 second : source_color;
uniform float reach = 110.;
uniform bool conifer = false;
varying vec3 hue;
varying vec3 n_world;
varying float crust;
void vertex(){
	vec3 base = MODEL_MATRIX[3].xyz;
	float distance_to = distance(CAMERA_POSITION_WORLD,base);
	float height = max(.0,VERTEX.y-base.y);
	float profile = 1.-smoothstep(reach*.74,reach,distance_to);
	vec4 age=INSTANCE_CUSTOM;
	float load = age.y;
	float flex = (height*.114 + (.036*(1.-UV.y)))*gust(VERTEX.xz,TIME);
	VERTEX.xz += vec2(1.,.42)*flex;
	VERTEX = mix(base,VERTEX,profile);
	n_world=normalize(NORMAL+vec3(0.,.64,0.));
	hue = mix(first,second,age.x)*(.68+.58*age.b)*(.55+.56*COLOR.r);
	hue *= 1.-.21*climate.y;
	crust = load*smoothstep(.19,1.1,n_world.y+.22+.31*sin(VERTEX.x*5.+VERTEX.y*6.));
}
void fragment(){
	vec4 frond = texture(sprig,UV);
	if (COLOR.g < .5) { frond = vec4(.185,.138,.078,1.); }
	ALPHA=frond.a;
	ALPHA_SCISSOR_THRESHOLD=.42;
	NORMAL=mat3(VIEW_MATRIX)*normalize(n_world);
	vec3 tint = hue*frond.rgb;
	tint = mix(tint,vec3(.47,.56,.65)*(.51+frond.g),crust*.91);
	ALBEDO=tint;
	BACKLIGHT=tint*(conifer?.32:.49);
	ROUGHNESS=.89;
}
