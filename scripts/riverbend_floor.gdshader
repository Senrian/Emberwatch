shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D bark:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rings:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 axis;
varying float age;
varying float snow;
varying float scale;
varying float shade;
void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	float d=distance(CAMERA_POSITION_WORLD,center);
	scale=1.-smoothstep(19.,32.,d);
	if(COLOR.r>.12)scale*=INSTANCE_CUSTOM.b*(1.-smoothstep(8.,17.,d));
	axis=NORMAL;
	age=INSTANCE_CUSTOM.r;
	snow=clamp(INSTANCE_CUSTOM.g+.76*climate.z,.0,1.);
	shade=INSTANCE_CUSTOM.a;
	if(COLOR.r>.12 && scale>.001)VERTEX=mix(center+MODEL_MATRIX[0].xyz*.39+MODEL_MATRIX[2].xyz*.28,VERTEX,scale);
	else if(scale<.001)VERTEX=center;
}
void fragment(){
	if(scale<1. && threshold(FRAGCOORD.xy)>scale)discard;
	vec3 n=normalize(axis);
	vec3 tint;
	float peel=0.;
	if(COLOR.r<.128){
		vec2 p=UV*vec2(.28,.57)+vec2(.0,shade);
		vec3 wood=texture(bark,p).rgb;
		vec2 relief=texture(rings,p).rg*2.-1.;
		vec3 side=normalize(cross(n,vec3(.62,.368,.84)));
		n=normalize(n+.54*(side*relief.x+cross(side,n)*relief.y));
		float moss=smoothstep(.023,.24,wood.g)*(1.-age*.52)*smoothstep(.18,.92,n.y);
		tint=mix(wood*mix(vec3(.61,.523,.427),vec3(.917,.81,.68),age),vec3(.061,.086,.022),moss);
		tint*=mix(.49,1.,smoothstep(.31,.79,UV.x));
		tint*=mix(.48,1.,shade);
	} else{
		float stripe=sin(UV.x*195.+.31*sin(UV.y*4.6));
		float ridges=.83+.16*stripe*(1.-smoothstep(.014,.043,fwidth(UV.x)));
		tint=mix(vec3(.372,.249,.111),vec3(.568,.413,.248),COLOR.g)*ridges;
		if(COLOR.r>.67){
			float fleck=texture(bark,UV*vec2(.19,.24)).g;
			tint=mix(vec3(.174,.051,.015),vec3(.581,.234,.034),age)*(.67+1.54*fleck);
			tint*=.71+.38*smoothstep(.66,.96,UV.y);
			peel=.38;
		}
	}
	NORMAL=mat3(VIEW_MATRIX)*n;
	ALBEDO=mix(tint*(1.-climate.y*.261),vec3(.497,.581,.646),snow*smoothstep(.13,.81,n.y));
	ROUGHNESS=.84-peel-.16*climate.y;
	SPECULAR=.16+.31*peel;
}
