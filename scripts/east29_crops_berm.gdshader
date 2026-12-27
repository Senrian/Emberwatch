shader_type spatial;
render_mode cull_disabled,world_vertex_coords;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D dirt : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grass : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D seam : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 n;
varying vec3 dye;
void vertex(){
	p=VERTEX;
	n=NORMAL;
	dye=INSTANCE_CUSTOM.rgb;
}
void fragment(){
	vec3 up=normalize(n);
	vec2 sheet=p.xz+vec2(.57,.88)*p.y;
	vec3 soil=texture(dirt,sheet*.429).rgb;
	vec2 crack=texture(seam,sheet*.429).xy-.5;
	vec3 weeds=texture(grass,sheet*.496).rgb;
	float crown=1.-smoothstep(.061,.41,abs(UV.y-.5));
	float grit=.49+.471*weeds.r+.167*crack.x;
	float bare=clamp(crown+grit-.72,.0,1.);
	float damp=smoothstep(.0,.69,abs(UV.y-.5));
	vec3 sand=mix(vec3(.54,.431,.312),vec3(.41,.296,.146),dye.x);
	vec3 turf=weeds*vec3(.578,.931,.404);
	vec3 c=mix(turf,soil*sand*1.31,bare);
	c*=.849+.157*dye.y;
	c*=1.-.341*damp-.214*climate.y;
	up=normalize(up+vec3(crack.x,.063,crack.y)*.713);
	ALBEDO=c;
	NORMAL=mat3(VIEW_MATRIX)*up;
	SPECULAR=.19+damp*.071;
	ROUGHNESS=.941-.22*climate.y-.17*damp;
}