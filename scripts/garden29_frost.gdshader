shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D snow : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grains : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D drifts : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool berry=false;
varying vec3 p;
varying vec3 n;
varying vec3 dye;
varying float fade;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	n=NORMAL;
	p=VERTEX;
	dye=INSTANCE_CUSTOM.rgb;
	float d=length(base-CAMERA_POSITION_WORLD);
	float height=max(.0,p.y-base.y);
	if(berry){
		float wind=gust(p.xz,TIME)*height*height;
		VERTEX.xz+=vec2(.051,.03)*wind;
		fade=1.-smoothstep(tree_range*.68,tree_range*.989,d);
	}else{
		fade=1.-smoothstep(tree_range*1.08,tree_range*1.38,d);
		VERTEX.y-=(1.-fade)*.44;
	}
}
void fragment(){
	if(berry && fade<1. && threshold(FRAGCOORD.xy)>fade)discard;
	vec3 up=normalize(n);
	vec2 g=p.xz*.18;
	vec2 grain=texture(grains,g).xy-.5;
	vec3 powder=texture(snow,g).rgb;
	vec3 lines=texture(drifts,p.xz*.0165).rgb;
	float distance_from_eye=distance(CAMERA_POSITION_WORLD,p);
	float packed=smoothstep(9.,98.,distance_from_eye)*.91;
	vec3 sugar=mix(powder,lines,packed);
	vec3 c=sugar*(.87+.139*dye.r);
	float rough=.831;
	if(berry){
		vec3 bark=vec3(.183,.084,.043)*(.72+.42*cos(UV.x*51.+44.*UV.y));
		float white=smoothstep(.39,.836,up.y+.26*grain.y)*dye.g;
		if(COLOR.r<.26){
			c=mix(bark*COLOR.g,c,white);
		}else if(COLOR.r<.87){
			c=mix(vec3(.49,.023,.008),vec3(.146,.004,.002),dye.r);
			c*=.14+.91*COLOR.b;
			c=mix(c*COLOR.g,sugar,.31*white);
			rough=.374;
		}
	}else{
		c*=COLOR.g+.137;
		up=normalize(up+vec3(grain.x,.16*grain.y,grain.y)*(.91-.67*packed));
	}
	NORMAL=mat3(VIEW_MATRIX)*up;
	ALBEDO=c*(1.-.127*climate.y);
	ROUGHNESS=rough-.28*climate.y;
	SPECULAR=.34;
}