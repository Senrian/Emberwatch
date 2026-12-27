shader_type spatial;
render_mode world_vertex_coords,cull_disabled,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D base:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D bark:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fissures:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 summer:source_color;
uniform vec3 tender:source_color;
uniform bool timber=false;
uniform bool conifer=false;
instance uniform float detail_load=1.;
varying vec3 shade;
varying vec3 n;
varying vec3 p;
varying float fade;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float d=length(CAMERA_POSITION_WORLD-root);
	fade=detail_load*smoothstep(-7.,7.,handover(root)-d);
	p=VERTEX-root;
	n=NORMAL;
	if(fade<.001){
		VERTEX=root;
	}else{
		float age=INSTANCE_CUSTOM.g;
		VERTEX.xz+=wood_motion(VERTEX,root,TIME);
		if(!timber){
			n=normalize(n+vec3(.0,.21,.0));
			float flex=sin(1.72*VERTEX.x+1.687*VERTEX.z-TIME*(3.71+.45*age));
			float flutter=(1.-UV.y)*(.023+.024*climate.x)*(conifer?.57:1.);
			VERTEX+=vec3(flex,flex*.51,.43*flex)*flutter;
			float exposure=smoothstep(.17,1.,length(p.xz)*.31+p.y*.063);
			shade=mix(summer,tender,age)*(.56+.49*exposure)*COLOR.r;
		}
	}
}
void fragment(){
	if(fade<.999&&threshold(FRAGCOORD.xy)>fade)discard;
	vec3 normal=normalize(n);
	vec3 c;
	if(timber){
		ALPHA=1.;
		ALPHA_SCISSOR_THRESHOLD=.366;
		vec2 uv=vec2(1.57*UV.x,p.y*.56);
		vec2 relief=texture(fissures,uv).xy-.5;
		vec3 grain=texture(bark,uv).rgb;
		vec3 tangent=normalize(cross(normal,vec3(.016,1.,.017)));
		normal=normalize(normal+.93*(tangent*relief.x+cross(tangent,normal)*relief.y));
		float moss=1.-smoothstep(.18,1.81,p.y+relief.y*.37);
		c=mix(grain*vec3(.64,.617,.531),vec3(.086,.123,.035)*(.56+.74*grain.r),moss*.48);
	}else{
		vec4 tex=texture(base,UV);
		ALPHA=tex.a;
		ALPHA_SCISSOR_THRESHOLD=.367;
		c=shade*tex.rgb;
		BACKLIGHT=c*(.29+.43*(1.-UV.y));
	}
	ALBEDO=c*(1.-.183*climate.y);
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
	ROUGHNESS=.886-.191*climate.y;
	SPECULAR=.197;
}
