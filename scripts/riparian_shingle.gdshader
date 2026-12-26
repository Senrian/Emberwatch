shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D basin:filter_linear,repeat_disable;
uniform sampler2D granite:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fissure:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 grid;
varying vec3 up;
varying float wet;
varying float fade;
varying vec2 stone_uv;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	vec4 field=textureLod(basin,(VERTEX.xz-grid.xy+.5)/grid.zw,0.);
	float height=VERTEX.y-base.y;
	VERTEX.y=field.x+height-.009;
	float seed=seed_at(base.zx);
	float reach=tree_range*(.54+.16*seed);
	fade=1.-smoothstep(.77*reach,reach,distance(CAMERA_POSITION_WORLD,base));
	if(fade<.001)VERTEX=base;
	wet=1.-smoothstep(-.036,.181,VERTEX.y-field.z-.084*COLOR.b);
	up=NORMAL;
	stone_uv=(VERTEX.xz+vec2(.38,-.77)*VERTEX.y)*.579+COLOR.rg;
}
void fragment(){
	if(fade<1. && threshold(FRAGCOORD.xy)>fade)discard;
	vec3 base=texture(granite,stone_uv).rgb;
	vec2 crack=texture(fissure,stone_uv).xy*2.-1.;
	vec3 n=normalize(up);
	vec3 t=normalize(cross(n,vec3(.97,.08,.04)));
	n=normalize(n+.76*(t*crack.x+cross(t,n)*crack.y));
	NORMAL=mat3(VIEW_MATRIX)*n;
	vec3 warm=mix(vec3(.67,.71,.786),vec3(1.,.81,.64),COLOR.g);
	float glint=max(wet,climate.y);
	float hue=.42+.86*COLOR.r;
	float band=abs(fract(stone_uv.y*14.+stone_uv.x*32.+base.r*.81)-.5);
	float salt=1.-smoothstep(.016,.05+fwidth(band),band);
	base*=1.+.47*salt*smoothstep(.65,.87,COLOR.b);
	ALBEDO=base*warm*hue*(.51+.49*COLOR.a)*(1.-.39*glint);
	ROUGHNESS=.78-.51*glint;
	SPECULAR=.18+.19*glint;
}
