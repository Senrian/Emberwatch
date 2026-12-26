shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/understory_passage.gdshaderinc"
uniform sampler2D sedge : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float reach = 34.;
uniform vec3 traveler = vec3(10000.);
varying vec3 tint;
varying float grain;
varying vec3 tip;
void vertex(){
	vec3 center = MODEL_MATRIX[3].xyz;
	float d = distance(CAMERA_POSITION_WORLD,center);
	float y = COLOR.g;
	grain = COLOR.b;
	float fade = 1.-smoothstep(reach*.61,reach,d);
	float wave = gust(VERTEX.xz,TIME);
	float pulse = sin(VERTEX.x*4.04+VERTEX.z*1.41-TIME*4.32);
	float bend = mix(y*y,COLOR.a,grain);
	float drag=mix(.094*wave,.16*wave+.032*pulse,grain)*bend*MODEL_MATRIX[1].y;
	VERTEX.xz+=vec2(1.,.42)*drag;
	VERTEX.y-=.24*abs(drag);
	vec3 delta = VERTEX-traveler;
	float push = (1.-smoothstep(.075,.49,dot(delta,delta)))*bend;
	VERTEX.xz += delta.xz*(.61*push);
	VERTEX.y -= max(0.,VERTEX.y-center.y)*.72*push;
	VERTEX=settle_stem(VERTEX,center);
	VERTEX=mix(center,VERTEX,fade);
	vec4 patch=INSTANCE_CUSTOM;
	vec3 live = mix(vec3(.118,.171,.043),vec3(.235,.152,.053),patch.r);
	live = mix(live,vec3(.39,.32,.204),patch.g);
	tint = mix(live,vec3(.26,.185,.066),grain)*(.53+.83*COLOR.r)*patch.a;
	tint *= mix(.47,1.,y*.84+.16)*(1.-.3*climate.y);
	tip = normalize(NORMAL+vec3(.04,.44,.08));
}
void fragment(){
	vec3 blade=texture(sedge,UV).rgb;
	float v=max(blade.r,max(blade.g,blade.b));
	ALPHA=v;
	ALPHA_SCISSOR_THRESHOLD=mix(.026,.065,grain);
	ALBEDO=tint*clamp(.49+v*3.58,.51,1.54);
	NORMAL=mat3(VIEW_MATRIX)*normalize(tip);
	ROUGHNESS=.93;
	BACKLIGHT=ALBEDO*.23;
}
