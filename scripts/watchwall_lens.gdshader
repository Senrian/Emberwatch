shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float strength=.0;
uniform float alarm=.0;
varying vec3 pos;
void vertex(){
	pos=VERTEX;
}
void fragment(){
	vec2 q=pos.xz*2.;
	float r=length(q);
	float ring=.173+.093*cos(r*151.);
	float focus=pow(clamp(abs(dot(NORMAL,VIEW)),0.,1.),8.);
	float radiant=smoothstep(.0,.36,1.-r);
	vec3 bulb=mix(vec3(.713,.819,.977),vec3(.914,.828,.631),alarm);
	vec3 glass=mix(vec3(.047,.081,.107),vec3(.387,.467,.427),focus*ring+.048);
	ALBEDO=glass+bulb*strength*(radiant+ring*.89+focus*1.391+exp(-r*r*7.)*2.763);
}
