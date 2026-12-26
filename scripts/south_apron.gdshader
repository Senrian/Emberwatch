shader_type spatial;
uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool textured=false;
void fragment(){
	vec3 c=texture(base,UV).rgb;
	// Retain the source garment's seams and creases while dyeing the
	// brightly-coloured bodice and waistband indigo for the kitchen.
	float purple=smoothstep(.012,.067,min(c.r-c.g,c.b-c.g));
	float cotton=dot(c,vec3(.47,.18,.35));
	float threads=1.+.026*cos(UV.x*1264.)+.036*sin(UV.y*1231.);
	vec3 dye=mix(vec3(.009,.023,.036),vec3(.139,.271,.336),clamp(cotton*2.7,.0,1.));
	ALBEDO=mix(c,dye*threads,purple);
	ROUGHNESS=.847;
	SPECULAR=.211;
	if(textured){
		NORMAL_MAP=texture(detail,UV).rgb;
		NORMAL_MAP_DEPTH=.64;
	}
}
