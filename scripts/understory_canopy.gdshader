shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D foliage : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 base_tint : source_color;
uniform vec3 burnished : source_color;
uniform float needle = 0.0;
uniform bool fixed_tree = false;
varying vec3 pigment;
varying vec3 bough;
varying vec3 normal_world;
varying float cold;
varying float fade;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float dist = length(CAMERA_POSITION_WORLD-base);
	float age = seed_at(base.xz);
	fade = fixed_tree ? 1.0 : smoothstep(-6.0,7.0,handover(base)-dist);
	if (fade <= 0.0) {
		VERTEX = base;
	} else {
		vec3 rel = VERTEX-base;
		float inner = clamp(length(rel.xz)*.37+.06*rel.y, .25,1.0);
		vec3 hue = mix(base_tint, burnished, smoothstep(.09,.97,age));
		pigment = hue * (.85+.32*seed_at(base.zx)) * mix(.57,1.13,inner);
		cold = min(1.0,winter(base)*(1.0+climate.z*.27));
		bough = VERTEX;
		normal_world = normalize(NORMAL+vec3(.0,.21,.0));
		VERTEX.xz += wood_motion(VERTEX,base,TIME);
		float ripple = sin(dot(bough,vec3(1.23,1.87,.82))-TIME*(3.84+age));
		float flutter = (1.0-UV.y)*(.027+.036*climate.x)*(1.0-.44*needle);
		VERTEX += vec3(ripple,ripple*.51,.45*ripple)*flutter;
	}
}
void fragment() {
	if (fade < 1.0 && threshold(FRAGCOORD.xy)>fade) { discard; }
	vec4 leaf = texture(foliage,UV);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = .37;
	vec3 n = normalize(normal_world);
	NORMAL = mat3(VIEW_MATRIX)*n;
	vec3 c = leaf.rgb * pigment * COLOR.r * (1.0-.18*climate.y);
	float tip = (1.0-UV.y);
	if(cold>.005) {
		float patch = sin(dot(bough,vec3(.61,2.5,.93))) + .53*sin(dot(bough,vec3(2.69,.68,1.72)));
		float load = cold*smoothstep(.32,1.13,.46 + n.y*.41 + .36*patch + tip*.14);
		float lit = dot(leaf.rgb,vec3(.34,.54,.12));
		vec3 snow = vec3(.59,.68,.79)*(.38+lit*.78)*mix(.74,1.14,COLOR.r);
		c = mix(c,snow,.91*load);
	}
	ALBEDO = mix(c,vec3(dot(c,vec3(.23,.66,.11))),.067+.12*needle);
	ROUGHNESS = .91-.16*climate.y;
	BACKLIGHT = c*(.31+.38*tip)*(1.0-.36*needle);
}
