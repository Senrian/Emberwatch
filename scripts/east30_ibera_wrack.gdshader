shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D chalk:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pores:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D cedar:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 p;
varying vec3 crown;
varying vec3 dye;
varying float moisture;
varying flat float part;

void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float eye=length(CAMERA_POSITION_WORLD-root);
	float seed=INSTANCE_CUSTOM.x;
	float reach=mix(27.,42.,smoothstep(63.,93.,tree_range))*(.911+.089*seed);
	float above=VERTEX.y-root.y;
	part=COLOR.a;
	p=VERTEX;
	float wet=INSTANCE_CUSTOM.z;
	float t=sin(TIME*1.317+root.x*.33+root.z*.73);
	moisture=max(climate.y,smoothstep(.19,.86,wet+.094*t));
	if(part>.37&&part<.56){
		float roll=.017*max(.0,t-.1)*wet*UV.y;
		VERTEX+=vec3(.3*roll,roll,.81*roll);
	}
	float f=1.-smoothstep(.69*reach,reach,eye);
	VERTEX=mix(root,VERTEX,f);
	crown=NORMAL;
	dye=COLOR.rgb*mix(vec3(.694,.74,.789),vec3(1.241,1.071,.923),seed);
	dye*=.646+.393*smoothstep(-.016,.094,above);
}
void fragment(){
	vec3 ink=dye;
	vec3 up=normalize(crown);
	float gloss=.879;
	if(part<.1){
		vec2 at=(p.xz+vec2(.264,.919)*p.y)*1.137;
		vec3 grain=texture(chalk,at).rgb;
		vec2 fault=texture(pores,at).xy-.5;
		ink*=.489+2.169*grain;
		up=normalize(up+vec3(fault.x,.0,fault.y)*1.19);
	}else if(part<.34){
		vec3 wood=texture(cedar,UV*vec2(1.17,.631)).rgb;
		ink*=.51+1.89*wood;
		float fiber=cos(UV.x*99.841+.371*sin(17.*UV.y));
		ink*=1.+.161*fiber;
	}else if(part<.57){
		float vein=1.-smoothstep(.011,.107,abs(UV.x-.5));
		ink*=.817+.397*vein+.177*sin(UV.x*56.+UV.y*7.79);
		gloss=.556;
	}else{
		float ring=sin(.419*cos(UV.x*31.416)+319.*UV.y);
		ink*=.918+.187*ring+.146*UV.x;
		gloss=part<.8?.374:.718;
	}
	vec3 face=normalize(mat3(VIEW_MATRIX)*up);
	NORMAL=dot(face,VIEW)<.0?-face:face;
	ALBEDO=ink*(1.-.41*moisture);
	SPECULAR=.227+.487*moisture;
	ROUGHNESS=max(.113,gloss-.357*moisture);
}
