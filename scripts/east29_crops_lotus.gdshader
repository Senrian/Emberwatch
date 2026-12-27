shader_type spatial;
render_mode cull_disabled,world_vertex_coords;
#include "res://scripts/understory_wind.gdshaderinc"
varying vec3 p;
varying vec3 n;
varying vec3 color;
varying float part;
varying float reed;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	float h=VERTEX.y-base.y;
	p=VERTEX;
	n=normalize(NORMAL+vec3(.0,.16,.0));
	part=COLOR.a;
	reed=INSTANCE_CUSTOM.a;
	float d=distance(CAMERA_POSITION_WORLD,base);
	float fade=1.-smoothstep(.91*tree_range,tree_range*1.197,d);
	VERTEX.xz+=vec2(.118,.053)*gust(base.xz,TIME)*max(.0,h)*max(.0,h);
	VERTEX=mix(base,VERTEX,fade);
	if(INSTANCE_CUSTOM.r>1.5)VERTEX=base;
	color=COLOR.rgb*(.79+.29*INSTANCE_CUSTOM.r);
	color*=vec3(.91+.23*INSTANCE_CUSTOM.g,.981,.91+.23*INSTANCE_CUSTOM.b);
}
void fragment(){
	float wet=climate.y;
	vec3 tint=color;
	if(part>.2 && part<.42){
		float vein=1.-smoothstep(.0,.106,abs(sin(UV.x*9.)));
		float rib=pow(abs(sin(UV.y*67.+sin(UV.x*8.))),12.);
		float close=1.-smoothstep(.023,.11,max(fwidth(UV.x),fwidth(UV.y)));
		tint+=vec3(.079,.156,.043)*close*(.83*vein+.48*rib);
		vec2 small=p.xz*43.;
		float pearl=smoothstep(.866,.979,seed_at(floor(small)));
		float bead=pearl*(1.-smoothstep(.03,.154,length(fract(small)-.5)));
		tint+=bead*.31*close;
	}else if(reed>.56){
		tint*=.90+.159*seed_at(floor(UV*vec2(19.,53.)));
	}else if(part>.53 && part<.76){
		tint*=.829+.106*cos(35.*UV.x-1.79*UV.y);
	}
	vec3 crown=mat3(VIEW_MATRIX)*normalize(n);
	NORMAL=dot(crown,VIEW)<.0?-crown:crown;
	ALBEDO=tint*(1.-.153*wet);
	BACKLIGHT=tint*.271;
	ROUGHNESS=.71-.21*wet;
	SPECULAR=.211;
}
