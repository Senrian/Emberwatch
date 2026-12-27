shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/understory_passage.gdshaderinc"
uniform vec3 traveler=vec3(10000.);
varying float age;
varying float fade;
varying float family;
varying vec3 pigment;
varying vec3 n;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	float h=max(.0,VERTEX.y-base.y);
	float d=distance(CAMERA_POSITION_WORLD,base);
	float reach=tree_range*1.57;
	fade=1.-smoothstep(.76*reach,reach,d);
	family=COLOR.a;
	bool picked=INSTANCE_CUSTOM.r>1.5;
	age=INSTANCE_CUSTOM.r-(picked?2.:.0);
	float tip=smoothstep(.44,.839,h);
	float spring=.48*tip*(picked?.0:1.);
	float wind=gust(VERTEX.xz,TIME);
	float ripple=sin(dot(VERTEX,vec3(4.73,7.23,4.16))-TIME*5.11+INSTANCE_CUSTOM.b*6.28)*.008;
	float flex=min(1.4,h*h)*.076*wind+h*ripple;
	VERTEX.xz+=vec2(flex,flex*.364);
	VERTEX.y-=flex*flex*.31;
	if(picked){
		VERTEX.y-=.227*smoothstep(.34,.993,h);
		VERTEX.xz=mix(VERTEX.xz,base.xz,.124*tip);
	}
	if(d<12.){
		vec2 toward=VERTEX.xz-traveler.xz;
		float pressure=(1.-smoothstep(.036,.47,dot(toward,toward)))*(1.-smoothstep(1.,1.93,abs(base.y-traveler.y)));
		VERTEX.xz+=toward*pressure*h*.87;
		VERTEX.y-=pressure*h*.26;
		VERTEX=mix(VERTEX,settle_stem(VERTEX,base),.26);
	}
	n=normalize(NORMAL+vec3(-flex*.47,.53,.0));
	pigment=COLOR.rgb*(.53+.49*tip)*(.84+.26*age);
	if(family>.16){
		if(picked)pigment*=vec3(.497,.711,.761);
		else pigment=mix(pigment,vec3(.259,.449,.044),spring);
	}
	if(fade<.001)VERTEX=base;
}
void fragment(){
	if(fade<.999&&threshold(FRAGCOORD.xy)>fade)discard;
	float blade=abs(UV.x-.5);
	vec3 color=pigment;
	if(family>.16){
		float spine=1.-smoothstep(.0,.029,blade);
		float vein=1.-smoothstep(.07,.129,abs(fract(10.7*UV.y-4.23*blade)-.5));
		float detail=1.-smoothstep(.06,.21,fwidth(UV.y));
		color*=.926+detail*(.167*spine+.136*vein+.071*cos(37.16*UV.y));
		BACKLIGHT=color*.33;
	}
	vec3 normal=mat3(VIEW_MATRIX)*normalize(n);
	NORMAL=dot(normal,VIEW)<.0?-normal:normal;
	ALBEDO=color*(1.-.19*climate.y);
	ROUGHNESS=.734-.219*climate.y;
	SPECULAR=.249;
}
