shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fissures : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool aspen = false;
uniform bool fixed_tree = false;
varying float fade;
varying vec3 root;
varying vec3 n_world;
varying vec3 wood;
void vertex() {
	root = MODEL_MATRIX[3].xyz;
	wood = VERTEX-root;
	n_world = NORMAL;
	fade = fixed_tree ? 1.0 : smoothstep(-6.0,7.0,handover(root)-distance(CAMERA_POSITION_WORLD,root));
	if (fade<=0.0) VERTEX = root;
	else VERTEX.xz += wood_motion(VERTEX,root,TIME);
}
void fragment(){
	if (fade < 1.0 && threshold(FRAGCOORD.xy)>fade) { discard; }
	vec2 axis = vec2(UV.x*1.6, wood.y*.52 + seed_at(root.xz));
	axis.x += sin(wood.y*2.71)*.009+.03*sin(wood.y*.97);
	vec3 c = texture(bark,axis).rgb;
	vec2 crack = texture(fissures,axis).xy*2.0-1.0;
	vec3 n = normalize(n_world);
	vec3 along = normalize(cross(n,vec3(.003,1.,0.)));
	n = normalize(n + (along*crack.x + cross(along,n)*crack.y)*.88);
	NORMAL = mat3(VIEW_MATRIX)*n;
	float relief = clamp(.26+dot(c,vec3(1.,1.,.67)),.32,1.11);
	float side = .5+.5*sin(wood.y*4.3+wood.z*6.28+wood.x*1.62);
	float moss = (1.0-smoothstep(.08,.92,wood.y)) * (.47 + .39*side);
	vec3 base = aspen ? vec3(1.63,1.64,1.55)*(.77+.26*side) : vec3(.66,.61,.58);
	c = mix(c*base*relief,vec3(.07,.092,.032)*relief,moss);
	float drift = winter(root);
	float rim = 1.0-smoothstep(.08,.48,wood.y+.12*side);
	ALBEDO = mix(c*(1.0-.27*climate.y),vec3(.48,.55,.65)*relief,drift*rim*.82);
	ROUGHNESS = .88-.18*climate.y;
	SPECULAR = .16;
}
