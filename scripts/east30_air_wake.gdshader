shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float surge=0.;
uniform float flow=0.;
uniform float age=0.;
uniform float sun=1.;
float hash(vec2 q){
	vec3 p=fract(vec3(q.xyx)*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+31.54);
	return fract((p.x+p.y)*p.z);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),u.x),u.y);
}
void fragment(){
	vec2 p=(UV-vec2(.5,.0))*vec2(14.,21.);
	float left=sign(p.x);
	float x=abs(p.x);
	float z=p.y;
	float length_m=mix(4.,20.,surge);
	float t=z/length_m;
	vec2 q=vec2(x*4.+left*2.113,(z-flow)*1.5);
	float bubbles=noise(q*1.497)+.5*noise(q*4.32);
	float warp=.14*(noise(q*.439)-.5)+.16*sin(z*1.2-age*7.)*t;
	float fan=x-1.11-z*(.232-.048*surge)-warp;
	float outer=1.-smoothstep(.012,.28+.081*z,abs(fan));
	float step_foam=1.-smoothstep(.0,.49+.073*z,abs(x-1.02+warp));
	float vapor=smoothstep(.29,.89,bubbles)*max(outer,step_foam*.74);
	float active=smoothstep(.0,.172,surge)*smoothstep(.0,.053,t)*(1.-smoothstep(.081,1.,t));
	ALBEDO=mix(vec3(.418,.655,.678),vec3(.89,.964,.98),bubbles*.57)*sun;
	ROUGHNESS=.55;
	ALPHA=active*(vapor*.694+outer*.172);
}
