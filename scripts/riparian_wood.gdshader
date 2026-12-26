shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://scripts/riparian_swing.gdshaderinc"
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D furrow : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 axis_world;
varying float height;
varying float fade;
void vertex() {
	vec3 base=MODEL_MATRIX[3].xyz;
	height=VERTEX.y-base.y;
	float seed=seed_at(base.zx);
	fade=1.-smoothstep(tree_range*2.17+seed*23.,tree_range*2.63+seed*23.,distance(CAMERA_POSITION_WORLD,base));
	VERTEX+=windward(VERTEX,base,COLOR.b,TIME);
	VERTEX=shore_contact(VERTEX,base,COLOR.b,TIME);
	VERTEX=trim_shoot(VERTEX,base);
	axis_world=NORMAL;
}
void fragment() {
	if(fade<1. && threshold(FRAGCOORD.xy)>fade)discard;
	vec2 uv=UV+vec2(.012*sin(UV.y*24.1+.51*UV.x),0.);
	vec3 wood=texture(bark,uv).rgb;
	vec3 flakes=texture(bark,uv*3.71).rgb;
	wood*=.71+.52*clamp(dot(flakes,vec3(1.37,1.12,.91)),.13,1.17);
	vec3 n=normalize(axis_world);
	vec3 tangent=normalize(cross(n,vec3(.086,.982,.073)));
	vec2 detail=texture(furrow,uv).xy*2.-1.;
	n=normalize(n+.71*(detail.x*tangent+detail.y*cross(tangent,n)));
	NORMAL=mat3(VIEW_MATRIX)*n;
	float knot=.48+.52*sin(34.8*UV.x+4.1*sin(2.18*UV.y));
	float fissure=clamp(.33+dot(wood,vec3(1.24,1.14,.91)),.31,1.22);
	float wet=1.-smoothstep(-.09,.31,height+.047*knot);
	vec3 old=wood*fissure*vec3(.756,.707,.631)*(.92+.12*knot);
	vec3 moss=vec3(.061,.071,.027)*fissure*(.71+.52*knot);
	old=mix(old,moss,(1.-smoothstep(.02,1.13,height))*(.35+.44*knot));
	vec3 branch=mix(old,vec3(.107,.092,.035)*fissure,smoothstep(.68,.96,COLOR.r));
	ALBEDO=branch*(.54+.46*COLOR.g)*(1.-.33*wet-.25*climate.y);
	ROUGHNESS=.81-.17*climate.y-.24*wet;
	SPECULAR=.16+.07*wet;
}
