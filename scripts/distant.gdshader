shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2DArray canopy : source_color, filter_linear_mipmap, repeat_disable;
varying flat float kind;
varying flat float fade;
varying flat float snow;
varying flat vec3 tone;
varying vec3 facing;
varying flat vec3 silhouette;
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
		// Give wind-exposed crowns an irregular profile beyond the range
		// of the branch mesh. Keep the root and the handover unchanged.
		float west=smoothstep(1984.,2180.,-base.x)*(1.-smoothstep(1650.,1790.,base.z));
		float rate=west*smoothstep(96.,177.,dist);
		float spruce=(kind<.5 || kind>2.5)?1.:.0;
		silhouette=vec3(rate,seed,(.17+.93*seed_at(base.zx+7.))*spruce);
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
	vec2 at=UV;
	if(silhouette.x>.0){
		float axis=at.x-.5;
		float layer=smoothstep(.22,.98,1.-at.y);
		float angle=at.y*19.13+silhouette.y*14.8;
		float tier=.092*sin(angle)+.051*sin(angle*1.63+.74);
		float sway=(silhouette.y-.5)*layer*.17;
		float taper=mix(-.12,silhouette.z,layer*layer);
		at.x+=silhouette.x*(sway+axis*(taper+tier));
		at.y+=silhouette.x*axis*tier*.42;
	}
	vec4 c = texture(canopy,vec3(at,kind),-.55);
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
