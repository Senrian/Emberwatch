shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_burley;
uniform sampler2D gravel : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D seams : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grit : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float wave_clock=0.;
uniform float rain=0.;
uniform float detail=1.;
varying vec3 position;
varying vec3 pigment;
varying float facing;

void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	float m=distance(origin,CAMERA_POSITION_WORLD)/(INSTANCE_CUSTOM.a*256.*detail);
	VERTEX=mix(VERTEX,origin,smoothstep(.72,1.,m));
	position=VERTEX;
	vec3 mineral=mix(vec3(.71,.86,1.),vec3(1.33,1.05,.84),INSTANCE_CUSTOM.g);
	pigment=(.53+.72*INSTANCE_CUSTOM.b)*mineral*COLOR.rgb;
	facing=NORMAL.y;
}

void fragment(){
	vec2 coord=position.xz+position.y*vec2(.31,-.42);
	vec3 gr=texture(gravel,coord*.75).rgb;
	vec3 weathered=texture(seams,coord*1.94).rgb;
	vec3 bumped=texture(grit,coord*1.97).xyz*2.-1.;
	float line=.075*sin(wave_clock*1.34+position.x*.17+position.z*.11)+.039*sin(wave_clock*.83+position.z*.41-position.x*.14);
	float tide=1.-smoothstep(-8.02,-7.62,position.y-line*.42-gr.r*.21);
	float darken=max(tide,rain*.84);
	vec3 tint=mix(gr,weathered,.33);
	float ao=.37+.68*smoothstep(-.38,.82,facing);
	ALBEDO=tint*pigment*(1.-.53*darken)*ao*1.59;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(bumped.x,.0,bumped.y)*.31);
	SPECULAR=.19+.33*darken;
	ROUGHNESS=.826-.48*darken;
}
