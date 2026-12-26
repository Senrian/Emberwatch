shader_type spatial;
render_mode cull_disabled,world_vertex_coords,specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
uniform vec4 clearing;
uniform bool economy=false;
uniform int kind=0;
uniform sampler2D leaves:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 hue;
varying vec3 up;
varying float frost;
// Shorter, bushier growth colonises the damp first terrace.
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	vec3 local=VERTEX-base;
	float height=max(.0,local.y);
	float d=distance(CAMERA_POSITION_WORLD,base);
	float reach=(kind==2?166.:138.)*(.89+INSTANCE_CUSTOM.w*.21)*(economy?.63:1.);
	float size=1.-smoothstep(.74*reach,reach,d);
	if(dot(clearing.zw,clearing.zw)>.1){
		vec2 r=base.xz-clearing.xy;
		vec2 q=vec2(dot(r,clearing.zw*vec2(1.,-1.)),dot(r,clearing.wz));
		size*=smoothstep(5.,7.12,max(abs(q.x),abs(q.y-.56)));
	}
	if(size<.001)VERTEX=base;
	else{
		float drift=gust(base.xz,TIME);
		float swish=gust(VERTEX.xz*1.67,TIME+12.);
		float extend=smoothstep(.0,1.52,height);
		float flex=(drift*.068+swish*extend*.031)*height;
		VERTEX.xz+=vec2(1.,.42)*flex;
		VERTEX=mix(base,VERTEX,size);
	}
	up=normalize(NORMAL+vec3(.0,.68,.0));
	float dry=INSTANCE_CUSTOM.r;
	if(kind==0)hue=mix(vec3(.253,.382,.153),vec3(.684,.331,.082),dry);
	else if(kind==1)hue=mix(vec3(.643,.524,.148),vec3(.793,.181,.053),dry);
	else hue=mix(vec3(.124,.164,.174),vec3(.223,.291,.324),dry);
	hue*=(.72+.59*INSTANCE_CUSTOM.b)*(.77+.49*COLOR.r)*(.53+.57*smoothstep(.06,1.13,height));
	hue*=1.-climate.y*.216;
	frost=clamp(INSTANCE_CUSTOM.g+.61*climate.z,.0,1.)*smoothstep(.02,1.17,up.y+.106*sin(VERTEX.x*5.+VERTEX.z*3.1));
}
void fragment(){
	vec4 t=texture(leaves,UV);
	if(COLOR.g<.5)t=vec4(.146,.126,.094,1.);
	ALPHA=t.a;
	ALPHA_SCISSOR_THRESHOLD=.43;
	vec3 n=normalize(up);
	NORMAL=mat3(VIEW_MATRIX)*n;
	vec3 base=t.rgb*hue;
	ALBEDO=mix(base,vec3(.49,.574,.632)*(.471+t.g),frost);
	BACKLIGHT=base*.36;
	ROUGHNESS=.87;
}
