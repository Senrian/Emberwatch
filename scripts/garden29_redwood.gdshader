shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"

uniform sampler2D bark: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D split: hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lichen: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D branch: source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform bool crown=false;
varying vec3 p;
varying vec3 n;
varying vec3 origin;
varying vec3 shade;

void vertex(){
	origin=MODEL_MATRIX[3].xyz;
	p=VERTEX-origin;
	n=NORMAL;
	float high=smoothstep(9.,48.,p.y);
	float spread=smoothstep(.51,8.,length(p.xz));
	float wind=gust(VERTEX.xz,TIME);
	float sway=wind*(.32*high+.114*spread);
	VERTEX.xz+=vec2(sway,.61*sway);
	float weather=INSTANCE_CUSTOM.r;
	float age=INSTANCE_CUSTOM.g;
	if(crown){
		vec3 olive=vec3(.614,.817,.52);
		vec3 spruce=vec3(.343,.617,.467);
		shade=mix(spruce,olive,weather)*mix(.43,1.34,COLOR.r);
		shade*=.74+.22*high+.17*spread;
		float ruffle=sin(dot(p,vec3(1.57,.87,.83))+TIME*3.1+weather*5.);
		VERTEX+=vec3(.043,.064,.021)*ruffle*(1.-UV.y)*(.78+.72*climate.x);
	}else{
		shade=mix(vec3(.796,.292,.117),vec3(.629,.403,.237),age);
	}
}
void fragment(){
	vec3 up=normalize(n);
	if(crown){
		vec4 twig=texture(branch,UV);
		ALPHA=twig.a;
		ALPHA_SCISSOR_THRESHOLD=.38;
		vec3 dye=shade*twig.rgb*(1.-.19*climate.y);
		float warm=smoothstep(28.,61.,p.y);
		ALBEDO=dye*(.93+.19*warm);
		ROUGHNESS=.93-.19*climate.y;
		BACKLIGHT=dye*(.382+.24*(1.-UV.y));
		up=normalize(up+vec3(.0,.34,.0));
	}else{
		ALPHA=1.;
		ALPHA_SCISSOR_THRESHOLD=.38;
		vec2 knot=vec2(.057*sin(UV.y*5.19+UV.x*11.),.063*cos(UV.y*7.34));
		vec2 strip=UV+knot*.32;
		vec3 coarse=texture(bark,strip*vec2(1.,.79)).rgb;
		vec3 secondary=texture(bark,strip*vec2(2.43,3.72)).rgb;
		vec2 cleft=texture(split,strip).xy*2.-1.;
		vec2 fibre=texture(split,strip*vec2(2.63,1.593)).xy*2.-1.;
		vec3 x=normalize(cross(up,vec3(.013,1.,.0)));
		vec3 y=cross(x,up);
		up=normalize(up+x*(.66*cleft.x+.31*fibre.x)+y*(.71*cleft.y+.36*fibre.y));
		float relief=clamp(.46+dot(secondary,vec3(.61,.69,.38)),.38,1.32);
		vec3 stem=vec3(dot(coarse,vec3(.4,.46,.14)))*shade*relief*1.68;
		float thread=pow(.5+.5*sin(strip.x*42.3+.8*sin(strip.y*3.)),4.);
		stem*=mix(.63,1.19,COLOR.r)*(.78+.26*thread);
		vec3 moss=texture(lichen,(p.xz+vec2(.09,.62)*p.y)*.376).rgb;
		float rim=(1.-smoothstep(.41,4.35,p.y+1.007*sin(p.x*4.19+p.z*3.21)));
		float load=smoothstep(.15,.71,moss.g*1.68+up.y*.37+COLOR.g*.21)*rim;
		vec3 ground=moss*vec3(.487,.787,.37)*relief;
		ALBEDO=mix(stem,ground,load*.86)*(1.-.28*climate.y);
		ROUGHNESS=.843-.29*climate.y;
		SPECULAR=.182;
	}
	NORMAL=mat3(VIEW_MATRIX)*up;
}
