shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D dew : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 n;
varying float h;
void vertex(){
	p=VERTEX;
	n=NORMAL;
	h=p.y-MODEL_MATRIX[3].y;
	float sway=.019*sin(4.7*TIME+dot(p.xz,vec2(2.7,1.43)))*gust(p.xz,TIME);
	VERTEX+=n*sway*smoothstep(.43,1.1,h);
}
void fragment(){
	vec2 dirt=texture(dew,UV*.29).xy-.5;
	vec3 up=normalize(n+vec3(dirt.x,.0,dirt.y)*.157);
	vec3 normal=normalize(mat3(VIEW_MATRIX)*up);
	normal=dot(normal,VIEW)<.0?-normal:normal;
	float side=1.-max(.0,dot(normal,VIEW));
	float edge=1.-smoothstep(.03,.716,h);
	float prism=pow(side,3.);
	float lap=fract(UV.x*.997);
	float seam=(1.-smoothstep(.016,.061,lap))*(1.-smoothstep(.03,.21,fwidth(UV.x)));
	float dirtiness=clamp(edge*.29+.31*dirt.y,.0,.7);
	vec3 c=mix(COLOR.rgb,vec3(.29,.191,.121),dirtiness);
	ALBEDO=c*(.87-.146*climate.y);
	NORMAL=normal;
	ROUGHNESS=.526-.251*climate.y;
	SPECULAR=.47;
	ALPHA=clamp(.319+.36*prism+edge*.24+.14*seam+dirt.x*.181+.086*climate.y,.17,.89);
}
