shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_schlick_ggx;
uniform sampler2D elevation: filter_linear, repeat_disable;
uniform sampler2D ripple: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D froth: source_color,filter_linear_mipmap,repeat_enable;
varying vec3 p;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=sin(TIME*1.34+p.x*.17+p.z*.11)*.075+sin(.83*TIME+p.z*.41-p.x*.14)*.039;
}
void fragment(){
	vec2 xz=p.xz;
	float bottom=texture(elevation,(xz+3074.)/6148.).r;
	float depth=max(.0,-8.-bottom);
	float far=distance(CAMERA_POSITION_WORLD,p);
	vec3 r1=texture(ripple,xz*.067+TIME*vec2(.023,.034)).xyz;
	vec3 r2=texture(ripple,xz.yx*.158+TIME*vec2(-.014,.041)).yxz;
	vec3 r3=texture(ripple,xz*.008+TIME*vec2(.006,-.005)).xyz;
	vec3 n=mix(mix(r1,r2,.38),r3,.28+.51*smoothstep(75.,340.,far));
	float white=smoothstep(.06,.43,texture(froth,xz*.079+TIME*.027).r);
	float foam=(1.-smoothstep(.21,1.74,depth+.58*sin(TIME*2.48+xz.x*.16+xz.y*.31)+white*.16))*(.42+.58*white);
	float f=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),4.);
	vec3 color=mix(vec3(.047,.39,.31),vec3(.014,.19,.221),smoothstep(.1,7.3,depth));
	color=mix(color,vec3(.009,.055,.112),smoothstep(3.,31.,depth));
	color+=.19*f*vec3(.39,.6,.75);
	ALBEDO=mix(color,vec3(.68,.85,.82),foam);
	NORMAL_MAP=n;
	NORMAL_MAP_DEPTH=.74-.31*smoothstep(14.,250.,far);
	ROUGHNESS=.195+foam*.57;
	METALLIC=.18;
	SPECULAR=.91;
}
