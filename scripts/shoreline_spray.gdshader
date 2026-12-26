shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D flecks : filter_linear_mipmap, repeat_enable;
uniform float wave_clock;
uniform float storm;
uniform vec3 color=vec3(.58,.71,.76);
varying vec2 seed;
varying float alpha;
varying float drop;

void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec4 rand=INSTANCE_CUSTOM;
	float clock=wave_clock;
	float marker=dot(origin.xz,vec2(.182,.136));
	float strike=(1.82*clock+.73*sin(marker+clock*.5)+.84*sin(origin.x*.317)+.527*(rand.x-.5))/TAU+.5;
	float cycle=floor(strike);
	float energy=.76+.37*sin(cycle*57.+origin.x*.49)+.19*sin(.87*origin.x-cycle*31.6);
	float start=fract(strike)-rand.w*.053;
	float sec=max(0.,start*3.45);
	float speed=3.82*energy*(.57+.73*rand.y)*(1.+storm*.34);
	float dist=distance(origin,CAMERA_POSITION_WORLD);
	float weight=(1.-smoothstep(109.,217.,dist))*smoothstep(.28,.73,energy);
	drop=step(.317,rand.z);
	vec3 offset=vec3((rand.x-.5)*3.02,-.056,rand.z*.42);
	offset.x+=sec*((rand.y-.37)*2.53+storm*.44);
	offset.z+=sec*(.13+.95*rand.z);
	float arc=sec*(speed-4.91*sec);
	float float_time=sec*(1.34+.46*rand.y-.61*sec);
	offset.y+=mix(float_time,arc,drop);
	float duration=mix(1.16,speed*.204,drop);
	alpha=weight*smoothstep(.0,.048,sec)*(1.-smoothstep(.37,1.,sec/max(duration,.05)));
	vec2 radius=vec2(.556+sec*.79);
	radius=mix(radius,vec2(.01+.024*rand.z,.026+.05*rand.x),drop);
	vec2 corner=(UV-.5)*radius*energy*step(.001,alpha);
	VERTEX=origin+offset+INV_VIEW_MATRIX[0].xyz*corner.x-INV_VIEW_MATRIX[1].xyz*corner.y;
	seed=rand.xy+vec2(.073,-.117)*sec;
}
void fragment(){
	float grain=texture(flecks,seed+UV*.26).b;
	float radius=length(UV-.5)*2.;
	float halo=1.-smoothstep(.12,1.,radius+.17*(grain-.48));
	float wisps=mix(.024+.168*grain,.83,drop);
	ALBEDO=color*(.72+.52*drop+.23*grain);
	ALPHA=alpha*halo*wisps;
}
