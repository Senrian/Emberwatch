shader_type spatial;
render_mode cull_disabled, unshaded;

uniform bool chandelier;
varying vec3 local_pos;

float noise(vec2 p) {
	vec3 n=fract(p.xyx*vec3(.1441,.119,.328));
	n+=dot(n,n.yzx+33.341);
	return fract((n.x+n.y)*n.z);
}
void vertex() {
	local_pos=VERTEX;
}
void fragment() {
	float y=chandelier?(local_pos.y+.782)/.253:(local_pos.y-.054)/.241;
	float x=min(abs(local_pos.x),abs(local_pos.z))/.089;
	if (chandelier) x=abs(length(local_pos.xz)-.14)*5.1;
	float swing=.048*sin(TIME*11.2)+.036*cos(TIME*16.87);
	vec2 q=vec2(x*.83,(y-.44+swing*.37)*1.64);
	float r=exp(-dot(q,q)*3.84);
	float wick=exp(-dot(q*vec2(2.,.81),q*vec2(2.,.81))*8.61);
	float soot=.57+.43*smoothstep(.0,.21,min(y,1.-y));
	float dust=noise(floor(local_pos.xy*712.)+floor(local_pos.zy*740.));
	vec3 amber=vec3(.811,.218,.017)*(.66+.73*r);
	vec3 flame=vec3(2.28,1.066,.192)*r+vec3(2.46,1.41,.522)*wick;
	ALBEDO=(amber+flame)*soot*(.945+swing+dust*.071);
}
