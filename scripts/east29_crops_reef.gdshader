shader_type spatial;
render_mode world_vertex_coords,cull_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D beach:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D coral:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 p;
varying vec3 up;
varying vec3 tint;
void vertex(){
	p=VERTEX;
	up=NORMAL;
	tint=INSTANCE_CUSTOM.rgb;
}
void fragment(){
	vec3 n=normalize(up);
	vec3 w=pow(abs(n),vec3(3.71));
	w/=max(.001,w.x+w.y+w.z);
	vec3 body=texture(beach,p.zy*.491).rgb*w.x+texture(beach,p.xz*.36).rgb*w.y+texture(beach,p.xy*.449).rgb*w.z;
	vec2 disturbance=p.xz*.26+vec2(.083,-.406)*p.y;
	vec3 grit=texture(coral,disturbance).rgb;
	vec2 ridges=texture(relief,disturbance*1.17).xy-.5;
	float washed=1.-smoothstep(-7.66,-6.23,p.y+.43*grit.r);
	vec3 lime=mix(body,vec3(.58,.47,.31)*(.56+.96*grit.g),.14+.671*tint.r);
	ALBEDO=lime*(1.-.44*washed-.14*climate.y);
	ROUGHNESS=.76-.42*washed;
	SPECULAR=.281+.246*washed;
	n=normalize(n+vec3(ridges.x,.16*ridges.x,ridges.y)*.739);
	NORMAL=mat3(VIEW_MATRIX)*n;
}