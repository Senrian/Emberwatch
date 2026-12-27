shader_type spatial;
render_mode blend_add,cull_disabled,unshaded,depth_draw_never,shadows_disabled;
uniform float night=0.;
uniform float rain=0.;
varying vec4 vehicle;
varying vec2 road;
// One instance covers all the head and tail lamp reflections of a
// passing vehicle. This is restricted to the level urban street grid.
void vertex(){
	vehicle=INSTANCE_CUSTOM;
	road=VERTEX.xz;
}
float seed(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1091,.0987,.0979));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.z)*q.y);
}
void fragment(){
	vec3 location=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 intersection=abs(mod(location.xz-vec2(7008.,1440.)+vec2(56.,48.),vec2(112.,96.))-vec2(56.,48.));
	vec2 crossroad=abs(mod(location.xz-vec2(7008.,1440.)+vec2(168.,144.),vec2(336.,288.))-vec2(168.,144.));
	vec2 span=vec2(4.)+3.*(1.-step(vec2(56.,48.),crossroad));
	vec2 margin=span-intersection;
	float lane=smoothstep(.042,.412,max(margin.x,margin.y));
	float range_fade=1.-smoothstep(50.,74.,length(VERTEX));
	bool rear=road.y>0.;
	float d=abs(road.y)-vehicle.x;
	float half_width=vehicle.x>4. ? .88 : (vehicle.x<1.8?.231:.616);
	float x=abs(road.x);
	float grain=seed(floor(location.xz*vec2(27.,24.)));
	float shimmer=.791+.231*rain*(grain+.48*sin(location.x*51.+location.z*42.));
	float runway=smoothstep(.0,.235,d);
	float width=rear?.361+.081*d:.411+.151*d;
	float height=rear?3.25+2.37*rain:11.83;
	float beam=1.-smoothstep(.0,width,abs(x-half_width));
	float cone=runway*(1.-smoothstep(.21,height,d));
	float reflection=beam*cone*mix(.37,.87,rain);
	float brightness=vehicle.w;
	vec3 result=vec3(.74,.866,1.)*(.082*beam+.018)*cone*night*brightness;
	if(rear){
		float stops=.038*night+.088*vehicle.y;
		result=vec3(.978,.027,.012)*stops*reflection;
		if(vehicle.w<.0)result+=vec3(.78,.927,1.)*(.084*beam+.033)*cone;
	}else{
		result=max(vec3(.0),result)+vec3(.691,.788,.831)*.024*reflection*night;
	}
	float enabled=max(step(.5,sign(road.x)*vehicle.z),step(1.5,abs(vehicle.z)));
	float turn_flash=step(.02,sin(TIME*7.921))*enabled;
	result+=vec3(1.,.37,.036)*turn_flash*reflection*.124;
	ALBEDO=result*lane*shimmer*range_fade;
	ALPHA=1.;
}
