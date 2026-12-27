shader_type spatial;
render_mode world_vertex_coords,cull_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D bark : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D seam : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grass : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D snow : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 ground;
varying vec3 normal;
varying vec3 state;
varying float fade;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float d=distance(CAMERA_POSITION_WORLD,p);
	fade=1.-smoothstep(tree_range*.89,tree_range*1.21,d);
	normal=NORMAL;
	ground=VERTEX;
	state=INSTANCE_CUSTOM.rgb;
}
void fragment(){
	if(fade<1. && threshold(FRAGCOORD.xy)>fade)discard;
	vec3 up=normalize(normal);
	vec2 xz=ground.xz+vec2(.53,.67)*ground.y;
	vec3 spots=texture(grass,xz*.63).rgb;
	vec3 wood=texture(bark,UV).rgb;
	vec2 relief=texture(seam,UV*1.08).xy-.5;
	vec3 color=wood*vec3(.79,.714,.647);
	vec3 moss=vec3(.156,.214,.057)*(.31+3.97*spots.g);
	float top=smoothstep(.07,.844,up.y+relief.y*.69+.17*(spots.g-.17));
	float wetness=clamp(.46*state.b+.65*climate.y,.0,1.);
	float radius=UV.y;
	if(COLOR.r>.47){
		float ripple=radius+.018*cos(UV.x*39.);
		float ring=.41+.23*cos(43.*ripple)+.27*sin(17.*ripple);
		float outline=max(1.-smoothstep(.43,.67,COLOR.b),smoothstep(.84,.97,ripple));
		color=mix(vec3(.31,.12,.041)*(.51+ring),vec3(.716,.617,.443),outline);
	}else if(COLOR.r>.23){
		float ring=.68+.11*cos(144.*radius+sin(UV.x*31.));
		float scar=pow(.5+.5*cos(UV.x*93.+1.7*radius),33.);
		color=mix(vec3(.22,.086,.031),vec3(.419,.231,.091),radius);
		color*=ring*(1.-.68*scar*radius);
	}else{
		float dew=smoothstep(.14,.61,.63*spots.g+.34*top+.23*relief.y);
		color=mix(color,moss,dew*state.r);
		vec3 side=normalize(cross(up,vec3(.023,.999,.152)));
		vec3 tilt=relief.x*side+relief.y*cross(side,up);
		up=normalize(up+tilt*.78);
	}
	float winter=state.g*top;
	vec3 powder=texture(snow,xz*.37).rgb;
	ALBEDO=mix(color*COLOR.g*(1.-.34*wetness),powder*vec3(.74,.82,.91),winter);
	ROUGHNESS=.87-.42*wetness+.09*winter;
	SPECULAR=.27;
	NORMAL=mat3(VIEW_MATRIX)*up;
}