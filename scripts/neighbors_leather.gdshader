shader_type spatial;
render_mode cull_disabled;
uniform vec3 tan : source_color = vec3(.331,.129,.053);
uniform bool lid=false;
float noise(vec2 p) {
	vec3 v=fract(p.xyx*.11369);
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	float n=noise(floor(UV*vec2(401.,241.)));
	float fold=.025*cos(UV.y*57.+sin(UV.x*31.));
	float edge=min(UV.y,1.-UV.y);
	float welt=1.-smoothstep(.025,.061,edge);
	float stitch=1.-smoothstep(.002,.012,abs(edge-.068));
	stitch*=1.-smoothstep(.27,.448,abs(fract(UV.x*61.)-.5));
	vec3 c=tan*(.751+.467*n+fold);
	c=mix(c,c*.46,welt);
	if(lid)c+=vec3(.166,.087,.024)*stitch;
	ALBEDO=c;
	ROUGHNESS=.583+n*.214;
	SPECULAR=.33;
}
