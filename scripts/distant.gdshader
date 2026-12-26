shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2DArray canopy : source_color, filter_linear_mipmap, repeat_disable;
varying flat float kind;
varying flat float fade;
varying flat float snow;
varying flat vec3 tone;
varying vec3 facing;
void vertex(){
	vec3 base = MODEL_MATRIX[3].xyz;
	float dist = length(CAMERA_POSITION_WORLD-base);
	fade = smoothstep(-6.0,7.0,handover(base)-dist);
	kind = INSTANCE_CUSTOM.r;
	if (fade >= 1.0) {
		VERTEX = base;
	} else {
		float seed = seed_at(base.xz);
		snow = winter(base);
		float side = kind < .5 ? 19.0 : (kind>2.5 ? 16.0 : 17.0);
		vec3 look = (CAMERA_POSITION_WORLD-base)/max(dist,.01);
		vec3 across = normalize(vec3(look.z+.00001,0.,-look.x));
		vec3 up = mix(vec3(0.,1.,0.),cross(look,across),smoothstep(.34,1.,abs(look.y))*.82);
		float size = smoothstep(0.,175.,1590.+186.*seed-dist);
		float y = .97-UV.y;
		float lean=(seed_at(base.zx)-.5)*.96*y;
		vec2 span = side*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz))*size;
		float sway = .14*y*y*gust(base.xz,TIME);
		VERTEX = base+across*((UV.x-.5)*span.x+lean)+up*y*span.y+vec3(sway,.0,sway*.42);
		facing = normalize(vec3(.13,.84,.19)+across*(UV.x-.5)*1.74);
		if (seed>.5) UV.x=1.-UV.x;
		tone = mix(vec3(.76,.84,.87),vec3(1.16,1.13,.92),seed);
		if (kind==2.0) tone *= vec3(.95,1.19-.33*seed,.98);
		if (kind<.5 || kind>2.5) tone*=vec3(.72,.77,.84);
		tone *= .81+.18*seed_at(base.zx);
	}
}
void fragment(){
	if (fade > 0.0 && threshold(FRAGCOORD.xy)<=fade) { discard; }
	vec4 c = texture(canopy,vec3(UV,kind),-.55);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = .31;
	NORMAL = mat3(VIEW_MATRIX)*normalize(facing);
	vec3 col = c.rgb*tone;
	float needles = smoothstep(.015,.11,c.g);
	col = mix(col,vec3(.66,.74,.84)*(.27+c.g),snow*needles*.76);
	col=mix(col,vec3(dot(col,vec3(.25,.65,.1))),.135);
	ALBEDO = col*mix(vec3(.39,.42,.46),vec3(.95,1.,1.04),smoothstep(.01,.91,1.-UV.y));
	ROUGHNESS = .94;
}
