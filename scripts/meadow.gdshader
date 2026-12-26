shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/understory_passage.gdshaderinc"
uniform float reach = 47.;
uniform vec3 traveler = vec3(10000.);
varying vec3 pigment;
varying vec3 grass_normal;
varying float light;
void vertex(){
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 stalk = VERTEX-base;
	float dist = distance(CAMERA_POSITION_WORLD,base);
	float fullness = 1.-smoothstep(reach*.62,reach,dist);
	vec4 patch = INSTANCE_CUSTOM; // dry fraction, snow, age, woodland shade
	if (fullness < .001) {
		VERTEX = base;
	} else {
		float bend = UV.y*UV.y;
		float wave = gust(VERTEX.xz,TIME);
		float pulse = sin(VERTEX.x*4.04+VERTEX.z*1.41-TIME*4.32);
		float drag = (.16*wave + .032*pulse)*bend*MODEL_MATRIX[1].y;
		VERTEX.xz += vec2(1.,.42)*drag;
		VERTEX.y -= .24*abs(drag);
		vec3 delta = VERTEX-traveler;
		float push = (1.-smoothstep(.075,.49,dot(delta,delta)))*bend;
		VERTEX.xz += delta.xz*(.64*push);
		VERTEX.y -= max(0.,stalk.y)*.71*push;
		VERTEX=settle_stem(VERTEX,base);
		VERTEX = mix(base,VERTEX,vec3(.48+.52*fullness,fullness,.48+.52*fullness));
		float dry = clamp(patch.x+COLOR.g*.28-.14,0.,1.);
		float husk = COLOR.b;
		vec3 tint = mix(vec3(.103,.158,.038),vec3(.266,.174,.059),dry);
		tint = mix(tint,vec3(.38,.31,.19),patch.y*.74);
		tint = mix(tint,vec3(.41,.298,.126),husk);
		tint = mix(tint,vec3(.62,.71,.74),patch.y*UV.y*UV.y*.51);
		float shadow = mix(.23,1.16,smoothstep(.0,.98,UV.y));
		pigment = tint*(.53+.81*COLOR.r)*(.76+.39*patch.z)*patch.a*shadow;
		pigment *= 1.-.29*climate.y;
		grass_normal = normalize(NORMAL+vec3(-.07*wave,.21,-.04*wave));
		light = UV.y*(.31+.07*wave);
	}
}
void fragment(){
	vec3 n = normalize(grass_normal);
	NORMAL = mat3(VIEW_MATRIX)*n;
	float rib = smoothstep(.35,.49,abs(UV.x-.5));
	ALBEDO = pigment*(1.-.13*rib);
	ROUGHNESS = .91;
	BACKLIGHT = ALBEDO*light;
}
