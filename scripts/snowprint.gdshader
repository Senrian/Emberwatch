shader_type spatial;
render_mode depth_draw_never, diffuse_burley, cull_back;
uniform sampler2D sole : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D snowpack : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float clock;
uniform float wind;
varying vec3 right_view;
varying vec3 forward_view;
varying vec2 sole_uv;
varying vec2 world_xz;
varying vec3 state;

float fleck(vec2 p) {
	vec3 t=fract(p.xyx*vec3(.103,.121,.097));
	t+=dot(t,t.yzx+28.1);
	return fract((t.x+t.z)*t.y);
}
void vertex(){
	float age=clock-INSTANCE_CUSTOM.y;
	float dist=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
	float fade=1.-smoothstep(15.,31.,dist);
	float mirror=-INSTANCE_CUSTOM.x;
	state=vec3(age,INSTANCE_CUSTOM.z,fade);
	sole_uv=VERTEX.xz*vec2(mirror/.19,1./.38)+.5;
	right_view=MODELVIEW_MATRIX[0].xyz*mirror;
	forward_view=MODELVIEW_MATRIX[2].xyz;
	world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	if(fade<=.001 || age>=58.) VERTEX=vec3(0.);
}
void fragment(){
	vec4 stamp=texture(sole,sole_uv);
	float depth=clamp(.68-stamp.b,0.,.63);
	vec2 eye=vec2(dot(VIEW,right_view),dot(VIEW,forward_view));
	// Offset the deep parts of the sole while keeping the raised lip fixed.
	vec2 slide=eye*vec2(.079,.039)*depth/max(.39,dot(VIEW,NORMAL));
	vec4 displaced=texture(sole,sole_uv-slide);
	stamp=mix(stamp,displaced,smoothstep(.31,.8,stamp.a)*.63);
	float grain=fleck(floor(world_xz*419.));
	float age=state.x;
	float wash=smoothstep(10.,58.,age);
	float erosion=.23*sin(world_xz.x*38.+world_xz.y*17.-clock*.73)+.29*grain;
	float coverage=1.-smoothstep(29.,57.,age+erosion*13.);
	float scoured=(1.-wash*.88)*state.y;
	vec2 slope=(stamp.rg-.5)*2.;
	slope*=clamp(scoured*(.99+.06*grain),.0,1.);
	NORMAL=normalize(NORMAL*sqrt(max(.11,1.-dot(slope,slope)))+right_view*slope.x+forward_view*slope.y);
	float cavity=clamp((.68-stamp.b)*1.58,0.,1.);
	float edge=clamp((stamp.b-.68)*3.,0.,1.);
	vec3 snow=texture(snowpack,world_xz*.18).rgb;
	vec3 tint=mix(vec3(.67,.75,.82),vec3(.41,.54,.71),cavity);
	float light=1.-.45*cavity*scoured+.18*edge;
	ALBEDO=snow*tint*(light+.079*(grain-.5));
	ROUGHNESS=.81-.18*cavity+.06*wind;
	SPECULAR=.26;
	AO=1.-.49*cavity*scoured;
	ALPHA=clamp(stamp.a*coverage*state.z*(.98-.52*wash),0.,1.);
}
