shader_type spatial;
render_mode cull_disabled;
uniform vec3 wool:source_color;
uniform vec3 cap:source_color;
void fragment(){
	float brim=1.-smoothstep(.09,.096,UV2.y);
	vec3 tint=mix(wool,cap,UV2.x);
	vec2 f=vec2(UV.x*92.,UV2.y*168.);
	float fade=1.-smoothstep(.28,.89,max(fwidth(f.x),fwidth(f.y)));
	float thread=sin(f.x*6.283+.63*sin(6.283*f.y))*fade;
	float knit=cos(f.y*6.283+abs(fract(f.x)-.5)*6.)*fade;
	float hem=1.-smoothstep(.001,.002,abs(UV2.y-(UV2.x>.5?.052:-.032)));
	float seam=1.-smoothstep(.0004,.0011,abs(UV2.y-(UV2.x>.5?.060:-.038)));
	tint=mix(tint,vec3(.49,.351,.216),hem*.53+seam*.42);
	ALBEDO=tint*(.94+.18*thread+.095*knit)*(1.-.11*brim);
	ROUGHNESS=.91;
	SPECULAR=.24;
	RIM=.21;
	RIM_TINT=.72;
}
