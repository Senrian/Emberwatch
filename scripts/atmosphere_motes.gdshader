shader_type spatial;
render_mode depth_draw_never, blend_add, ambient_light_disabled, specular_disabled;

// Faceted grains are lit by the directional shadow map. Nothing is added in
// the shade of a trunk, a building, or a passing cloud.
uniform float clock=0.;
uniform float strength=.0;
varying float transmission;
varying vec3 chaff;

void vertex(){
	vec4 id=INSTANCE_CUSTOM;
	float beat=clock*(.425+.456*id.a)+TAU*id.g;
	float flutter=sin(beat*2.3+id.b*4.13);
	vec3 offset=vec3(
		(.104+.184*id.a)*clock+sin(.636*beat)*.387,
		sin(beat)*.292+sin(.31*beat)*.26+cos(beat*1.364)*.112,
		-.054*clock+cos(beat+id.b)*.287);
	// Recycle only outside a spherical fade. Translating or turning the camera
	// never moves a grain across the scenery.
	vec3 centre=mod(16.*id.xyz+offset-CAMERA_POSITION_WORLD+8.,16.)-8.;
	float distance_m=length(centre);
	float fade=smoothstep(.827,2.9,distance_m)*(1.-smoothstep(5.28,7.966,distance_m));
	float scale=.0023+.00616*id.a*id.a;
	vec3 shape=vec3(1.11+.183*flutter,.638,.864-.13*flutter);
	VERTEX=centre+VERTEX*shape*scale;
	transmission=fade*strength*(.681+.182*flutter);
	chaff=mix(vec3(.881,.582,.239),vec3(.941,.901,.694),id.r);
}
void fragment(){
	ALBEDO=chaff;
	ALPHA=transmission;
}
void light(){
	if(LIGHT_IS_DIRECTIONAL){
		float phase=max(.0,dot(-VIEW,LIGHT));
		float scatter=.056+1.295*pow(phase,6.);
		DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*scatter;
	}
}
