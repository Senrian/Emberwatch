shader_type spatial;
render_mode cull_disabled,world_vertex_coords,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D granite:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D soil:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float reach=136.;
varying vec3 color;
varying vec3 n;
varying vec3 p;
varying float part;
varying float fade;
varying float above;
varying float hue;
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	float range_to_eye=distance(CAMERA_POSITION_WORLD,foot);
	float edge=reach*mix(.76,1.,smoothstep(61.,93.,tree_range));
	fade=1.-smoothstep(edge*.81,edge,range_to_eye);
	p=VERTEX;
	n=NORMAL;
	part=COLOR.a;
	color=COLOR.rgb;
	above=VERTEX.y-foot.y;
	hue=INSTANCE_CUSTOM.y;
	if(part>.316 && part<.711){
		float h=max(.0,above);
		float flex=gust(p.xz,TIME)*min(1.3,h)*.069;
		float wave=sin(dot(p,vec3(1.67,5.69,3.92))-TIME*4.164);
		float y=h*.261+.518;
		float motion=flex+.011*wave;
		VERTEX+=vec3(motion,.36*motion,.43*motion)*min(.657,h);
		n=normalize(n+vec3(-.21*flex,.437,.0));
		if(part<.53){
			vec3 growth=mix(vec3(.63,.847,.731),vec3(1.286,1.173,.87),INSTANCE_CUSTOM.x);
			color*=growth*clamp(.51+y*.41,.47,1.11);
		}else if(part<.649){
			vec3 white=vec3(.979,.866,.714);
			vec3 rose=vec3(.811,.151,.316);
			vec3 scarlet=vec3(.772,.059,.081);
			vec3 purple=vec3(.576,.131,.744);
			vec3 bloom=mix(white,rose,smoothstep(.09,.369,hue));
			bloom=mix(bloom,scarlet,smoothstep(.417,.647,hue));
			bloom=mix(bloom,purple,smoothstep(.703,.919,hue));
			color=bloom*(.57+.46*color.r);
		}
	}
	if(fade<.001)VERTEX=foot;
}
void fragment(){
	if(fade<.999&&threshold(FRAGCOORD.xy)>fade)discard;
	vec3 ink=color;
	vec3 surface=normalize(n);
	float wet=climate.y;
	float rough=.81;
	float metal=.0;
	float near=1.-smoothstep(.036,.131,fwidth(UV.y));
	float ridge=abs(UV.x-.5);
	if(part<.109){
		vec3 grit=texture(granite,p.xz*.731+p.y*vec2(.7,.3)).rgb;
		ink=mix(ink,grit,.67);
		ink*=.79+.193*smoothstep(.017,.084,above);
	}else if(part<.179){
		metal=.71;
		rough=.491;
		ink*=.873+.21*seed_at(floor(p.xz*181.));
	}else if(part<.261){
		ink=mix(ink,texture(grain,UV*vec2(.94,1.2)).rgb,.49);
	}else if(part<.313){
		ink=texture(soil,p.xz*.571).rgb*vec3(.39,.31,.227);
	}else if(part<.51){
		float spine=1.-smoothstep(.0,.047,ridge);
		float veins=.5+.5*cos(78.*UV.y-31.*ridge);
		ink*=.897+near*(.18*spine+.14*veins);
		BACKLIGHT=ink*.386;
		rough=.716;
	}else if(part<.696){
		ink*=.879+.16*UV.y+.136*near*cos(17.*ridge);
		BACKLIGHT=ink*.392;
		rough=.764;
	}else if(part>.74 && part<.782){
		float rim=smoothstep(.1,.57,above);
		vec3 clay=mix(ink,vec3(.081,.243,.277),smoothstep(.29,.63,hue));
		ink=clay*(.741+.24*rim+.057*cos(above*157.136));
		rough=.381;
	}else if(part>.816){
		vec3 stone=texture(granite,p.xz*.761+p.y*vec2(.613,.477)).rgb;
		float edge=smoothstep(.19,.23,above);
		ink=mix(ink,stone,.417)*vec3(.791,.856,.946)*(.74+.417*edge);
		rough=.771-.227*edge;
	}
	vec3 normal=normalize(mat3(VIEW_MATRIX)*surface);
	NORMAL=dot(normal,VIEW)<.0?-normal:normal;
	ALBEDO=ink*(1.-.23*wet);
	ROUGHNESS=rough-.17*wet;
	METALLIC=metal;
	SPECULAR=.241+.18*metal;
}
