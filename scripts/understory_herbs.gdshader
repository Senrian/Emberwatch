shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/understory_passage.gdshaderinc"
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D roughness_map : filter_linear_mipmap, repeat_disable;
uniform float reach = 41.;
uniform vec3 traveler = vec3(10000.);
uniform int species = 0; // yellow flower, white flower, bracken, sedge
varying vec3 tone;
varying vec3 n_world;
void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 rel = VERTEX-center;
	float distance_to = distance(CAMERA_POSITION_WORLD,center);
	float size = 1.-smoothstep(reach*.68,reach,distance_to);
	float height = max(0.,rel.y);
	// Keep the stems rooted. The exposed tips travel farther than the base.
	float motion = .19*height*gust(VERTEX.xz,TIME);
	VERTEX.xz += vec2(1.,.42)*motion;
	vec3 delta = VERTEX-traveler;
	float push = 1.-smoothstep(.08,.53,dot(delta,delta));
	VERTEX.xz += delta.xz*push*height;
	VERTEX.y -= .56*push*height;
	VERTEX=settle_stem(VERTEX,center);
	VERTEX = mix(center,VERTEX,size);
	n_world = normalize(NORMAL+vec3(0.,1.35,0.));
	tone = mix(vec3(.87,1.06,.81),vec3(1.13,.92,.71),INSTANCE_CUSTOM.r);
	tone *= (.7+.59*INSTANCE_CUSTOM.b)*(1.-.25*climate.y);
}
void fragment(){
	vec3 c = texture(color_map,UV).rgb;
	float mask = max(c.r,max(c.g,c.b));
	// Imported fern has an opaque diffuse JPEG. Its cutout is preserved in
	// the original green roughness channel, with one outside the fronds.
	if (species==2) {
		float r = texture(roughness_map,UV).g;
		mask = (1.-r)*.19;
		c *= vec3(.83,1.03,.89);
	} else if(species==3) {
		c *= 1.74;
	}
	ALPHA = mask;
	ALPHA_SCISSOR_THRESHOLD = .015;
	vec2 nr = texture(normal_map,UV).xy*2.-1.;
	vec3 axis = normalize(n_world);
	axis = normalize(axis + vec3(nr.x,.03,nr.y)*.42);
	NORMAL = mat3(VIEW_MATRIX)*axis;
	ALBEDO = c*tone;
	BACKLIGHT = ALBEDO*.41;
	ROUGHNESS = .88-.12*climate.y;
	SPECULAR = .19;
}
