shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
uniform float night=0.;
uniform float damp=0.;
uniform float aboard=0.;
varying vec2 local;
float seed(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1291,.0863,.1072));
	q+=dot(q,q.zxy+18.34);
	return fract((q.x+q.z)*q.y);
}
void vertex(){
	local=vec2(abs(NORMAL.x)>abs(NORMAL.z)?VERTEX.z:VERTEX.x,VERTEX.y);
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	// The baker reserves UV for numeric finishes (glass is 9), while
	// UV2 carries the physical 0..1 coordinates of a single pane.
	vec2 edge=abs(clamp(UV2,vec2(0.),vec2(1.))-.5)*2.;
	float rim=pow(clamp(max(edge.x,edge.y),0.,1.),9.);
	float streak=0.;
	if(damp>.03 && length(VERTEX)<16.){
		vec2 q=local*vec2(67.,52.)+vec2(0.,TIME*.251);
		vec2 cell=floor(q);
		vec2 delta=fract(q)-vec2(.196+.597*seed(cell),.38+.125*seed(cell+1.));
		float d=length(delta*vec2(1.24,.947));
		streak=(1.-smoothstep(.067,.181,d))*step(1.-damp*.371,seed(cell+31.));
		NORMAL=normalize(NORMAL+vec3(delta*streak*.248,0.));
	}
	ALBEDO=mix(vec3(.025,.091,.123),vec3(.69,.81,.87),.42*streak);
	ROUGHNESS=clamp(.198+.067*rim,.13,.51);
	METALLIC=.089;
	ALPHA=clamp((.427+.317*f+.156*rim-.144*night)*(1.-.824*aboard)+.251*streak,.054,.786);
}
