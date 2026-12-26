shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/understory_passage.gdshaderinc"
uniform sampler2D petals : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float reach=41.;
uniform vec3 traveler=vec3(10000.);
varying vec3 tint;
varying vec3 upright;
varying float type_id;
varying float ivory;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	float size=1.-smoothstep(reach*.67,reach,distance(CAMERA_POSITION_WORLD,base));
	float y=max(0.,VERTEX.y-base.y);
	float wind=gust(VERTEX.xz,TIME);
	VERTEX.xz+=vec2(1.,.42)*y*wind*.23;
	vec3 delta=VERTEX-traveler;
	float press=1.-smoothstep(.09,.57,dot(delta,delta));
	VERTEX.xz+=delta.xz*press*y;
	VERTEX.y-=.48*press*y;
	VERTEX=settle_stem(VERTEX,base);
	VERTEX=mix(base,VERTEX,size);
	type_id=COLOR.b;
	ivory=smoothstep(.34,.89,INSTANCE_CUSTOM.b);
	float brightness=(.53+.73*COLOR.r)*(1.-.16*climate.y);
	tint=vec3(.085,.149,.032)*brightness;
	if(type_id>.4) {
		tint=mix(vec3(.153,.11,.353),vec3(.31,.37,.59),COLOR.g)*brightness;
		tint=mix(tint,vec3(.61,.64,.65)*brightness,smoothstep(.74,.96,INSTANCE_CUSTOM.b));
	}
	upright=normalize(NORMAL+vec3(0.,1.18,0.));
}
void fragment(){
	float a=1.;
	vec3 pigment=tint;
	if(type_id>.11 && type_id<.39) {
		vec3 head=texture(petals,UV).rgb;
		a=max(head.r,max(head.g,head.b));
		float sun=smoothstep(.28,.79,head.r);
		pigment=mix(head,vec3(.96,.88,.68)*head.r,ivory*sun);
		pigment*=.91-.14*climate.y;
	}
	ALPHA=a;
	ALPHA_SCISSOR_THRESHOLD=.017;
	NORMAL=mat3(VIEW_MATRIX)*normalize(upright);
	ALBEDO=pigment;
	BACKLIGHT=pigment*.41;
	ROUGHNESS=.85;
}
