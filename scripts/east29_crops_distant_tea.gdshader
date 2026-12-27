shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
varying vec3 tint;
varying vec3 p;
varying vec3 n;
varying float fade;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	float d=distance(CAMERA_POSITION_WORLD,base);
	fade=smoothstep(1.04*tree_range,1.44*tree_range,d)*(1.-smoothstep(429.,531.,d));
	if(fade<.001){
		VERTEX=base;
	}else{
		n=normalize(NORMAL);
		p=VERTEX;
		tint=COLOR.rgb*(.719+.494*INSTANCE_CUSTOM.x)*(1.-.16*climate.y);
	}
}
void fragment(){
	if(fade<.999&&threshold(FRAGCOORD.xy+.5)>fade)discard;
	vec3 c=tint;
	float variation=sin(p.z*2.1+p.x*3.1)*.063+sin(p.x*.917+p.z*.191)*.067;
	float grain=seed_at(floor(p.xz*6.23));
	c*=.867+variation+.224*grain;
	ALBEDO=c;
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
	BACKLIGHT=c*.216;
	ROUGHNESS=.931;
	SPECULAR=.11;
}
