shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never;
uniform float pulse=.0;
uniform float seconds=.0;
uniform vec3 wash : source_color=vec3(.48,.65,.73);
void fragment(){
	vec2 q=UV-.5;
	float bank=length(q*vec2(.8,1.));
	float phase=bank*43.-seconds*9.5;
	float oscillation=.044*sin(phase)*pulse;
	NORMAL=normalize(NORMAL+TANGENT*oscillation+BINORMAL*.016*cos(phase*.75));
	float rim=1.-abs(dot(VIEW,NORMAL));
	float edge=smoothstep(.448,.50,max(abs(q.x),abs(q.y)));
	ALBEDO=wash;
	ROUGHNESS=.128;
	SPECULAR=.51;
	ALPHA=.128+rim*rim*.44+.114*edge+abs(oscillation)*.8;
}
