shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled;
uniform sampler2D stratus: source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 climate=vec3(.0);
uniform float tree_range=93.;
varying vec3 seed;
void vertex() {
	seed=INSTANCE_CUSTOM.xyz;
	float elapsed=TIME*(.51+.32*seed.g)+seed.b*6.28;
	float v=1.-UV.y;
	vec3 across=normalize(vec3(INV_VIEW_MATRIX[0].x,.0,INV_VIEW_MATRIX[0].z));
	vec3 base=MODEL_MATRIX[3].xyz;
	vec3 p=base+across*VERTEX.x*length(MODEL_MATRIX[0].xyz);
	p.y+=v*length(MODEL_MATRIX[1].xyz)*(.96+.13*sin(elapsed));
	p.xz+=vec2(.49,.17)*v*v*(1.+1.82*climate.x+.42*sin(elapsed+v*3.41));
	MODELVIEW_MATRIX=VIEW_MATRIX;
	VERTEX=p;
	NORMAL=vec3(.0,1.,.0);
}
void fragment(){
	float y=1.-UV.y;
	float t=TIME*.076+seed.r;
	vec2 uv=UV*vec2(.346,.55)+vec2(seed.g+t*.17,t);
	float a=texture(stratus,uv).r;
	float b=texture(stratus,uv*1.73+vec2(seed.g,t*.71)).r;
	float x=UV.x-.5+.11*(a-.49)+.034*cos(t*12.+y*7.61);
	float plume=smoothstep(.0,.17,y)*(1.-smoothstep(.22,.99,y));
	plume*=1.-smoothstep(.021,.21+.23*y,abs(x));
	float mist=clamp(a*.67+b*.43+.17,.0,1.);
	float d=length(VERTEX);
	ALBEDO=vec3(.76,.852,.837);
	ALPHA=plume*mist*smoothstep(.37,1.69,d)*(1.-smoothstep(48.,tree_range,d))*(.29+.096*seed.b);
	NORMAL=mat3(VIEW_MATRIX)*vec3(.0,1.,.0);
}
