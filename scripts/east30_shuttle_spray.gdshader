shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
uniform float age=0.;
uniform float rate=0.;
varying float fade;
float random_seed(float v){return fract(sin(v*23.587+3.643)*23765.32);}
void vertex(){
	float side=VERTEX.x;
	float index=VERTEX.y;
	float seed=index+796.*side;
	float u=random_seed(seed+2.);
	float z=random_seed(seed+7.);
	float k=random_seed(seed+12.);
	float life=fract(age*(1.167+1.971*k)+seed*.26741);
	bool aft=index>=192.;
	float velocity=(aft?1.327:2.735)*(.711+.538*u)*rate;
	float t=life*(.238+velocity*.137);
	float x=(aft?2.114:2.31+z*.42)+t*((aft?1.84:2.416)*u+.87)*rate;
	float lift=.174+(aft?.0:.15*z)+t*velocity-4.905*t*t;
	float along=(aft?9.479:-9.25+z*2.61)+t*(1.132+rate*(2.73+5.829*k));
	vec3 center=vec3(side*x,lift,along);
	float radius=(.016+.051*u)*(.641+.73*life)*rate;
	vec2 corner=VERTEX.z<.5?vec2(-1.,-1.):(VERTEX.z<1.5?vec2(1.,-1.):(VERTEX.z<2.5?vec2(1.,1.):vec2(-1.,1.)));
	vec3 dir=normalize(vec3(side*.173,velocity-9.81*t,3.64));
	VERTEX=center+vec3(radius*corner.x,.0,.0)+corner.y*radius*dir*1.64;
	fade=(1.-life)*smoothstep(.0,.211,lift)*smoothstep(.11,.64,rate);
}
void fragment(){
	float d=length((UV-.5)*2.);
	ALBEDO=vec3(.764,.938,.962);
	ALPHA=(1.-smoothstep(.067,1.,d))*fade*.592;
}
