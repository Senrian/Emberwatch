shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Each cylinder carries one continuous run of grain along its length.
// The end faces use a separate cut surface with off-centre growth rings.
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local_pos;
varying vec2 offset;
varying float rim;
varying float cap;
varying float length_m;
const float INV_TAU = .159154943;

void vertex(){
	local_pos=VERTEX;
	length_m=length(MODEL_MATRIX[1].xyz);
	rim=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL).y);
	cap=abs(NORMAL.y);
	float seed=float(INSTANCE_ID)+21.;
	offset=fract(vec2(seed*.381966,seed*.754877));
}
void fragment(){
	float ang=atan(local_pos.x+.00001,local_pos.z)*INV_TAU;
	vec2 uv=vec2(ang*.664,local_pos.y*length_m*.278)+offset;
	vec3 raw=texture(grain,uv).rgb;
	vec3 rough=texture(bark,uv*1.41).rgb;
	float wear=clamp(rough.r*4.67+.09,.0,.74);
	float patina=.36+sqrt(dot(raw,vec3(3.21,4.13,4.22)))+.56*wear;
	vec3 finished=mix(vec3(.195,.096,.042),vec3(.147,.087,.047),wear);
	vec3 tone=finished*patina*(.653+.467*COLOR.rgb)*(.851+.283*offset.x);
	float seam=1.-smoothstep(.69,.96,rim)*.584;
	vec3 n=texture(pores,uv).rgb;
	NORMAL_MAP=vec3(n.y,1.-n.x,n.z);
	NORMAL_MAP_DEPTH=.632;
	ALBEDO=tone*seam;
	ROUGHNESS=.72+.23*wear;
	if (cap>.75) {
		vec2 q=local_pos.xz+.147*(offset-.5);
		float r=length(q);
		float edge=length(local_pos.xz)*2.;
		float moisture=texture(grain,q*.63+offset).r;
		float phase=r*175.+sin(q.x*17.+offset.x)*.351+moisture*11.;
		float rings=sin(phase)*.083+.079*sin(.422*phase);
		float split=1.-smoothstep(.002,.009,abs(dot(q,normalize(offset-.5))+.008*sin(r*35.)));
		float fade=.75+rings+.225*smoothstep(.06,.42,r)-.38*split;
		ALBEDO=mix(vec3(.306,.181,.094)*fade,vec3(.1,.045,.02),smoothstep(.82,.99,edge));
		NORMAL_MAP_DEPTH=.115;
		ROUGHNESS=.915;
	}
	SPECULAR=.21;
}
