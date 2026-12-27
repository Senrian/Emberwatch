shader_type spatial;
render_mode cull_disabled,world_vertex_coords,diffuse_burley;
uniform sampler2D calcite : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grains : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D lichen : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 climate;
uniform float tree_range=93.;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=VERTEX;
	n=NORMAL;
}
void fragment(){
	vec3 up=normalize(n);
	vec2 drift=p.xz+vec2(.84,.48)*p.y;
	vec2 base=vec2(UV.x*1.4,UV.y*.61);
	vec2 ridges=texture(grains,base*vec2(1.17,.683)).xy-.5;
	vec3 bone=texture(calcite,base*vec2(2.87,.713)).rgb;
	vec3 moss=texture(lichen,drift*.624).rgb;
	float age=COLOR.g*.54+.76*bone.r;
	float air=COLOR.b;
	float crack=sin(UV.x*133.+ridges.y*1.24+UV.y*2.17);
	float grain=smoothstep(.81,.96,crack)*(1.-smoothstep(.108,.37,fwidth(UV.x*21.)));
	float dark=smoothstep(.1,.86,moss.g*2.73+.17*ridges.x+.173*COLOR.r)*(1.-air*.84);
	vec3 ivory=mix(vec3(.36,.26,.173),vec3(.733,.648,.458),.54*COLOR.r+age*.34+air*.19);
	ivory*=.64+.89*bone+.082*grain;
	vec3 bed=mix(ivory,vec3(.089,.13,.034)*(.72+.53*bone),dark*.51);
	ALBEDO=bed*(.81+.19*air)*(.93-.23*climate.y);
	ROUGHNESS=.786-.34*climate.y;
	SPECULAR=.247;
	if(distance(CAMERA_POSITION_WORLD,p)<tree_range){
		vec3 side=normalize(cross(up,vec3(.079,.971,.07)));
		up=normalize(up+(side*ridges.x+cross(side,up)*ridges.y)*.53);
	}
	NORMAL=mat3(VIEW_MATRIX)*up;
}