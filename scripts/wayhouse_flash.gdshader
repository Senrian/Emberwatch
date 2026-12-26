shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

float hash(vec2 a) {
	vec3 p=fract(a.xyx*vec3(.1381,.1657,.1321));
	p+=dot(p,p.yxz+32.3);
	return fract((p.x+p.y)*p.z);
}
float rough(vec2 q) {
	vec2 p=floor(q);
	vec2 f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(p),hash(p+vec2(1,0)),f.x),mix(hash(p+vec2(0,1)),hash(p+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 q=vec2(UV.x-.5,UV.y);
	float l=q.y;
	float n=rough(q*vec2(12.71,6.)-vec2(.0,TIME*11.93));
	q.x+=(n-.5)*.193*l;
	float dist=abs(q.x);
	float envelope=.141+sin(l*3.14)*(.13+.21*n);
	float core=1.-smoothstep(.02,.34,length(vec2(q.x,l*.51)));
	float haze=1.-smoothstep(.0,.407,dist);
	float taper=1.-smoothstep(.19,1.,l);
	float tongue=(1.-smoothstep(.018,envelope,dist))*taper;
	float opacity=core*.86+tongue*(.39+n*.44)+haze*taper*.116;
	ALBEDO=mix(vec3(1.27,.225,.028),vec3(3.73,2.33,.767),core);
	ALPHA=opacity*.734;
}
