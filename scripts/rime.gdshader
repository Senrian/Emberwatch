shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

float hash(vec2 p) {
	vec3 s = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	s += dot(s,s.yzx+33.33);
	return fract((s.x+s.y)*s.z);
}

float mist(vec2 p) {
	vec2 uv = fract(p);
	vec2 a = floor(p);
	uv=uv*uv*(3.-2.*uv);
	return mix(mix(hash(a),hash(a+vec2(1,0)),uv.x),
	           mix(hash(a+vec2(0,1)),hash(a+vec2(1)),uv.x),uv.y);
}

void fragment() {
	vec2 edge=min(UV,1.-UV);
	float chip=mist(UV*23.)*.066+mist(UV*57.)*.034+mist(UV*116.)*.02;
	float rime=1.-smoothstep(.01,.096,min(edge.x,edge.y*mix(.74,1.36,step(UV.y,.5)))-chip*.89);
	float grain=hash(floor(UV*572.));
	float rim=pow(1.-abs(dot(NORMAL, VIEW)),3.);
	ALBEDO=mix(vec3(.29,.45,.47),vec3(.72,.88,1.),rime);
	SPECULAR=.31;
	ROUGHNESS=.18+rime*.47;
	ALPHA=.045+rim*.19+rime*(.23+.32*grain);
}