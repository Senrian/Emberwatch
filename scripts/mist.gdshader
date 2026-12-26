shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D grime: filter_linear_mipmap, repeat_enable;
uniform sampler2D depth: hint_depth_texture, filter_nearest;
uniform vec3 outflow;
uniform vec3 bank;
uniform float span;
uniform bool drops;
varying vec2 phase;
varying float weight;

// The same impact point emits short ballistic arcs and slow drifting spray.
void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	float t=fract(seed.x+TIME*mix(.21,.44,seed.y)*(drops?3.71:1.));
	phase=vec2(t,seed.w);
	vec3 splash=bank*(seed.z-.5)*span;
	vec3 p=MODEL_MATRIX[3].xyz+splash;
	float diameter=0.;
	if(drops){
		float flight=.43+.93*seed.w;
		float u=flight*t;
		p+=outflow*((2.1+4.1*seed.y)*u+.85*seed.w);
		p.y+=4.905*u*(flight-u)-.067;
		p+=bank*u*(seed.x-.5)*4.5;
		diameter=(.023+.056*seed.w)*(1.-.63*t);
		weight=smoothstep(.0,.08,t)*(1.-smoothstep(.78,1.,t));
	} else {
		p+=outflow*((.5+.6*seed.y)*t*7.+1.1*seed.x);
		p.y+=t*(1.9+seed.w*4.7)-.37;
		p+=bank*(seed.w-.53)*t*8.;
		diameter=(2.9+3.4*seed.y)*(1.+.68*t);
		weight=smoothstep(.0,.137,t)*(1.-smoothstep(.29,1.,t));
	}
	vec3 view_pos=(VIEW_MATRIX*vec4(p,1.)).xyz;
	view_pos.xy+=VERTEX.xy*diameter;
	POSITION=PROJECTION_MATRIX*vec4(view_pos,1.);
	NORMAL=(INV_VIEW_MATRIX*vec4(0.,0.,1.,0.)).xyz;
}
void fragment(){
	vec2 q=UV-.5;
	float r=length(q);
	if(r>.5)discard;
	float fade=(1.-smoothstep(.01,.5,r))*weight;
	if(!drops){
		vec2 a=UV*vec2(.3,.37)+phase*vec2(.07,.235)+vec2(phase.y,phase.x*.27);
		vec4 noise=texture(grime,a);
		float opacity=smoothstep(.09,.79,noise.b*.45+noise.a*.55);
		float z=texture(depth,SCREEN_UV).r;
		vec4 world=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		vec4 particle=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,FRAGCOORD.z,1.);
		float diff=particle.z/particle.w-world.z/world.w;
		fade*=smoothstep(0.,1.1,diff)*(.052+opacity*.325);
	}
	ALBEDO=vec3(.72,.82,.89);
	ALPHA=fade;
	ROUGHNESS=.9;
	SPECULAR=.03;
}
