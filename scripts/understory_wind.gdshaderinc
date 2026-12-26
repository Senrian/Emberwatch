// World-space gusts follow the positive X/Z drift of the range's weather.
uniform vec3 climate = vec3(0.0); // wind front, ground wetness, blowing snow
uniform float tree_range = 90.0;
float seed_at(vec2 point) {
	vec3 a = fract(point.xyx * vec3(.1031,.1137,.1063));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x+a.y)*a.z);
}
float winter(vec3 base) {
	float legacy=max(smoothstep(898.0,1310.0,-base.z),smoothstep(95.0,163.0,base.y));
	float alpine=max(smoothstep(277.,367.,base.y),smoothstep(1263.,1644.,-base.z));
	return mix(legacy,alpine,smoothstep(1984.,2179.,-base.x)*(1.-smoothstep(1760.,1992.,base.z)));
}
float gust(vec2 xz, float t) {
	float phase = dot(xz,vec2(.149,.063)) - t * 1.38;
	float swell = .5 + .5*sin(phase*.36 + .58*sin(.12*xz.y-.71*t));
	return (.23 + swell*.43 + .33*sin(phase) + .17*sin(phase*2.31+.61*t))
		* (1.0 + 1.65*climate.x);
}
vec2 wood_motion(vec3 point, vec3 base, float time) {
	vec3 r = point-base;
	float bend = smoothstep(.85,16.0,r.y);
	float branch = min(dot(r.xz,r.xz)*.06,1.0);
	float flex = .184*bend + .076*branch;
	return vec2(1.0,.42)*flex*gust(point.xz,time);
}
// A tree changes representation individually within a staggered band.
float handover(vec3 base) {
	return tree_range*(.84 + .19*seed_at(base.zx));
}
float threshold(vec2 pixel) {
	return fract(52.982 * fract(dot(pixel, vec2(.06711056,.00583715))));
}
