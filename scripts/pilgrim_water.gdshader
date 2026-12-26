shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D ripple : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bottom : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float flow = .0;
uniform float wave_age = -12.;
varying vec3 p;
void vertex(){
	p=VERTEX;
	VERTEX.y+=.014*sin(p.x*4.29+TIME*2.11)+.011*sin(p.z*6.-TIME*2.71);
}
void fragment(){
	vec2 q=p.xz;
	float fall=step(.5,COLOR.r);
	vec2 uv=mix(q,vec2(p.x,p.y),fall);
	vec2 drift=vec2(.02,-.049+fall*(.46+flow*.38))*TIME;
	vec3 a=texture(ripple,uv*.265+drift).rgb;
	vec3 b=texture(ripple,uv.yx*.138+drift.yx*-.45).rgb;
	vec2 r=a.xy+b.yx-1.;
	float grit=texture(bottom,uv*.314+r*.042).r;
	vec2 c=uv*9.36+r*.76;
	float stripe=abs(sin(c.x+TIME*.67)+sin(c.y-TIME*.59)+sin(c.x*.61-c.y*.71));
	float caustic=(1.-smoothstep(.02,.25,stripe))*grit;
	float shore=smoothstep(.65,.975,UV.y+grit*.057+r.y*.036);
	vec3 deep=vec3(.005,.175,.174);
	vec3 mineral=vec3(.102,.502,.413);
	vec3 foam=vec3(.686,.854,.769);
	float edge=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
	float d=length(q-vec2(0.,.84));
	float expanding=exp(-abs(d-wave_age*2.6)*2.92);
	vec3 bed=mix(deep,mineral,clamp(grit*.53+UV.y*.44,.0,1.));
	vec3 water=mix(bed,foam,clamp(.65*shore+edge*.32+fall*(.17+.55*grit),.0,.94));
	ALBEDO=water+caustic*.069+expanding*.145;
	EMISSION=(.066+flow*.049)*vec3(.08,.72,.69)+.107*caustic+expanding*.2;
	NORMAL_MAP=vec3(.5+.38*r,.91);
	NORMAL_MAP_DEPTH=.68+.11*flow;
	ROUGHNESS=.135+.255*shore;
	METALLIC=.096;
	SPECULAR=.85;
}
