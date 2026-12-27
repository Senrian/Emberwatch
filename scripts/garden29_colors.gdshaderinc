// Lower, shaded portions hang on to their summer colour for longer.
vec3 acer(float tone) {
	vec3 red=mix(vec3(.299,.008,.009),vec3(.786,.047,.011),smoothstep(.02,.37,tone));
	vec3 ember=mix(red,vec3(.943,.237,.016),smoothstep(.31,.66,tone));
	vec3 amber=mix(ember,vec3(.973,.564,.043),smoothstep(.59,.79,tone));
	return mix(amber,vec3(.271,.345,.075),smoothstep(.83,1.07,tone));
}

vec3 pear(float tone) {
	vec3 fresh=mix(vec3(.177,.258,.076),vec3(.298,.413,.179),smoothstep(.05,.47,tone));
	vec3 bloom=mix(vec3(.857,.499,.47),vec3(.928,.893,.802),smoothstep(.51,.74,tone));
	return mix(fresh,bloom,smoothstep(.39,.63,tone));
}
