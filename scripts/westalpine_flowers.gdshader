shader_type spatial;
render_mode cull_disabled,world_vertex_coords,specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/understory_passage.gdshaderinc"
uniform float reach=32.;
uniform vec3 traveler=vec3(10000.);
varying vec3 pigment;
varying vec3 resting_normal;
varying float type_id;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	float phase=INSTANCE_CUSTOM.b;
	float extent=1.-smoothstep(.67*reach,reach,distance(base,CAMERA_POSITION_WORLD));
	float y=max(.0,VERTEX.y-base.y);
	float flex=.38*y*y*gust(VERTEX.xz,TIME);
	vec3 delta=VERTEX-traveler;
	float press=1.-smoothstep(.052,.56,dot(delta,delta));
	VERTEX.xz+=vec2(1.,.42)*flex+delta.xz*press*y;
	VERTEX.y-=press*y*.51+flex*flex*.37;
	VERTEX=settle_stem(VERTEX,base);
	VERTEX=mix(base,VERTEX,extent);
	type_id=COLOR.a;
	pigment=COLOR.rgb*mix(.78,1.1,phase)*(.98-.22*climate.y);
	if(type_id>.45 && type_id<.8){
		float blush=smoothstep(.54,.98,phase);
		pigment=mix(pigment,pigment.bgr*vec3(.79,.44,.88),.31*blush);
	}
	resting_normal=normalize(NORMAL+vec3(.0,.88,.0));
}
void fragment(){
	float axis=abs(UV.x-.5);
	float rib=.5+.5*cos((axis+.096*sin(UV.y*5.3))*43.);
	float detail=1.-smoothstep(.015,.21,fwidth(UV.y));
	vec3 color=pigment;
	if(type_id>.12 && type_id<.79){
		float vein=1.-smoothstep(.0,.052,axis);
		color*=1.+(rib*.136+vein*.26-.097)*detail;
	}
	NORMAL=mat3(VIEW_MATRIX)*normalize(resting_normal);
	ALBEDO=color;
	BACKLIGHT=color*mix(.26,.46,smoothstep(.2,.61,type_id));
	ROUGHNESS=.83;
}
