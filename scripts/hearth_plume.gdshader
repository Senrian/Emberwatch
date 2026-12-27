shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;

uniform sampler2D curls : repeat_enable, filter_linear_mipmap;
uniform vec2 wind=vec2(.84,-.127);
uniform vec3 sky_tint=vec3(.44,.531,.59);
uniform float density=.17;
uniform float clock_time=0.;
varying vec4 phase;

void vertex(){
	float key=INSTANCE_CUSTOM.y;
	float u=fract(INSTANCE_CUSTOM.x+clock_time*(.111+.019*key));
	float time=clock_time+7.*key;
	float lift=u*(7.81+1.32*key);
	vec2 drift=wind*(.52*u+u*u*6.1);
	drift+=vec2(sin(2.34*u+time*.947),cos(4.21*u+time*.671))*(.046+.524*u);
	drift+=vec2(INSTANCE_CUSTOM.zw-.5)*(.09+1.4*u);
	vec3 at=MODEL_MATRIX[3].xyz+vec3(drift.x,lift,drift.y);
	float thin=1.-smoothstep(124.,220.,distance(at,CAMERA_POSITION_WORLD));
	float size=.336+2.73*u+4.291*u*u;
	float angle=key*6.28+.311*time+INSTANCE_CUSTOM.z*3.15;
	mat2 orient=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
	vec2 local=orient*VERTEX.xy*size;
	vec3 pos=at+INV_VIEW_MATRIX[0].xyz*local.x+INV_VIEW_MATRIX[1].xyz*local.y;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
	phase=vec4(smoothstep(0.,.061,u)*(1.-smoothstep(.226,1.,u))*thin,u,key,time);
}
void fragment(){
	vec2 uv=UV;
	vec2 coord=uv-.5;
	vec2 offset=phase.z*vec2(.31,.05)+vec2(.009,-.051)*phase.w;
	float n=texture(curls,uv*.33+offset).r;
	float w=texture(curls,uv*.684+vec2(0.,.18*phase.y)-offset*.62).r;
	float radius=length(coord)*(1.146-.386*n);
	float plate=1.-smoothstep(.023,.471,radius);
	float scatter=clamp(.28+n*.77+w*.661,.0,1.83);
	ALBEDO=sky_tint*(.711+.473*n);
	ALPHA=phase.x*plate*scatter*density;
}