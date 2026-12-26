shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D fissure : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D frost : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float resonance = -12.0;
uniform float awakened = 0.0;

varying vec3 p;
varying vec3 n;
void vertex(){
	p=VERTEX;
	n=NORMAL;
}
void fragment(){
	vec2 q=vec2(p.x+.52*p.z,p.y+.27*p.z);
	vec2 ripple=texture(fissure,q*.11).xy-.5;
	float grain=texture(frost,q*.27+ripple*.025).r;
	vec3 wave=texture(fissure,(q+.29*ripple)*vec2(.43,.137)).rgb;
	float mist=smoothstep(.15,.84,grain);
	float edge=pow(1.-max(.0,dot(NORMAL,VIEW)),3.);
	float splits=abs(sin(q.x*3.27+.96*sin(q.y*1.8)+.18*q.y+3.18*ripple.x));
	float hairs=(1.-smoothstep(.007,.052,splits))*(.08+.7*mist);
	float strat=sin(q.y*3.25+ripple.y*4.1+q.x*.57+q.x*q.x*.05+sin(p.z*.810)*2.);
	float deposit=clamp(smoothstep(.55,.96,n.y+grain*.34)*.87+.43*hairs,.0,1.);
	vec3 body=mix(vec3(.011,.079,.143),vec3(.118,.45,.52),clamp(.31+.182*strat+.34*mist,.0,1.));
	body*=.48+.79*COLOR.rgb;
	vec3 pale=vec3(.63,.84,.91);
	ALBEDO=mix(body,pale,deposit*.91);
	METALLIC=.066;
	ROUGHNESS=clamp(.134+.27*mist+.29*deposit,.093,.782);
	SPECULAR=.68;
	NORMAL_MAP=wave;
	NORMAL_MAP_DEPTH=.29;
	BACKLIGHT=body*.52;
	float d=distance(p,vec3(0.,1.25,-1.4));
	float pulse=exp(-abs(d-resonance)*.97);
	float glow=.053+.051*mist+.36*hairs+.18*edge+.07*awakened;
	glow+=.032*awakened*sin(TIME*1.87+q.y*1.36);
	glow+=pulse*(.64+1.24*hairs+.61*edge);
	vec3 tint=mix(vec3(.036,.61,.97),vec3(.16,1.,.81),.47+.47*sin(.71*q.y+.4*q.x));
	EMISSION=tint*glow*(.39+.81*COLOR.a)+pale*.17*edge;
}
