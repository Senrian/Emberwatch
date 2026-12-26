shader_type spatial;
render_mode cull_disabled;

// UV carries object-space coordinates along and across each hand-scored loaf.
uniform float bake : hint_range(0.,1.) = 1.;
float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+31.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 v=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(hash(v),hash(v+vec2(1,0)),f.x),mix(hash(v+vec2(0,1)),hash(v+vec2(1)),f.x),f.y);
}
void fragment() {
	float grain=noise(UV*89.)*.58+noise(UV*191.)*.42;
	float toast=noise(UV*vec2(5.,3.9));
	float bloom=noise(UV*27.)*.35+toast*.65;
	float flour=smoothstep(.59,.89,bloom*.55+grain*.45)*.48;
	float split=smoothstep(.02,.82,COLOR.r);
	vec3 base=mix(vec3(.312,.059,.006),vec3(.961,.478,.087),.64*toast+.21*grain+.15*COLOR.g);
	base=mix(base,vec3(.97,.631,.235),split*(.66+.21*grain));
	base*=.79+.56*grain;
	base=mix(base,vec3(.87,.701,.466),flour);
	ALBEDO=mix(vec3(.893,.698,.431)*(.85+.22*grain),base,bake);
	ROUGHNESS=.688+.29*grain-.154*bake;
	SPECULAR=.285;
}
