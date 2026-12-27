shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D leaf:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D cane:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D grain:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 n;
varying vec3 tint;
varying float part;
varying flat vec3 crop;
void vertex(){
	n=NORMAL;
	vec3 root=MODEL_MATRIX[3].xyz;
	crop=INSTANCE_CUSTOM.rgb;
	part=COLOR.a;
	tint=COLOR.rgb;
	if(INSTANCE_CUSTOM.a<.01){
		VERTEX=root;
	}else if(part>.31&&part<.549){
		float age=crop.g*.489+.141*tint.g;
		float beat=sin(TIME*2.67+dot(VERTEX,vec3(2.86,1.74,1.147))+crop.r*TAU);
		float twist=beat*.026*gust(VERTEX.xz,TIME)*(1.-UV.y);
		VERTEX+=twist*vec3(.87,.63,.42);
		n=normalize(n+vec3(.0,.219,twist*1.379));
		tint*=mix(vec3(.731,.926,.97),vec3(1.371,.913,.631),age);
		tint*=.769+.376*crop.r;
	}else if(part>.71){
		float sweet=crop.b;
		vec3 sugar=mix(vec3(.737,.589,.064),vec3(.319,.424,.036),crop.r);
		tint=mix(tint,sugar*(.73+1.96*tint.r),sweet);
		tint*=.891+.243*crop.g;
	}
}
void fragment(){
	vec3 base=tint;
	vec3 normal=normalize(n);
	float rough=.839;
	float opacity=1.;
	if(part<.098){
		vec2 uv=vec2(UV.x*.41,UV.y*1.27);
		vec2 scratch=texture(grain,uv).rg-.5;
		vec3 wood=texture(cane,uv).rgb;
		base=mix(base*.893,wood,.31);
		vec3 axis=normalize(cross(normal,vec3(.113,.937,.157)));
		normal=normalize(normal+.711*(axis*scratch.x+cross(axis,normal)*scratch.y));
	}else if(part>.31&&part<.549){
		vec4 blade=texture(leaf,UV,-.28);
		float sun=smoothstep(.176,.897,dot(normal,vec3(.0,.94,.0)));
		opacity=blade.a;
		base*=blade.rgb*(.964+.217*sun);
		base+=vec3(.087,.053,.021)*smoothstep(.923,.994,blade.r);
		BACKLIGHT=base*.631;
		rough=.724;
	}else if(part>.71){
		float bloom=.54+.347*sin(dot(UV,vec2(19.,23.))+4.19*crop.g);
		float point=seed_at(floor(UV*vec2(56.,29.)));
		float fuzz=1.-smoothstep(.021,.083,max(fwidth(UV.x),fwidth(UV.y)));
		if(part<.864){
			base=mix(base,vec3(.261,.219,.371),(.084+.131*bloom)*(1.-crop.b));
			base*=.853+.223*smoothstep(.0,.711,1.-UV.y)+fuzz*(point-.5)*.119;
			rough=.421+.214*bloom;
		}else{
			float scute=sin(53.41*UV.y+1.69*sin(39.*UV.x));
			base*=.97+.117*scute;
			rough=.463;
		}
		BACKLIGHT=base*.097;
	}
	vec3 eye=normalize(mat3(VIEW_MATRIX)*normal);
	NORMAL=dot(eye,VIEW)<.0?-eye:eye;
	ALPHA=opacity;
	ALPHA_SCISSOR_THRESHOLD=.361;
	ALBEDO=base*(1.-climate.y*.21);
	ROUGHNESS=rough-.226*climate.y;
	SPECULAR=.243;
}
