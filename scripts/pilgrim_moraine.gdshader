shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D cliff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 w=pow(abs(normalize(n)),vec3(3.));
	w/=max(dot(w,vec3(1.)),.0001);
	vec3 q=p*.266;
	vec3 grain=texture(cliff,q.yz).rgb*w.x+texture(cliff,q.zx).rgb*w.y+texture(cliff,q.xy).rgb*w.z;
	vec3 shade=texture(relief,q.yz).rgb*w.x+texture(relief,q.zx).rgb*w.y+texture(relief,q.xy).rgb*w.z;
	vec3 drift=texture(snow,p.xz*.38+.065*p.y).rgb;
	float frosting=smoothstep(.35,.69,n.y+(drift.r-.46)*.56+(shade.r-.5)*.41);
	vec3 basalt=mix(vec3(.024,.042,.051),vec3(.269,.277,.286),clamp(.077+grain.r*1.63,.0,1.));
	ALBEDO=mix(basalt,vec3(.43,.55,.636)+drift*.367,frosting);
	ROUGHNESS=.707+.185*frosting;
	NORMAL_MAP=shade;
	NORMAL_MAP_DEPTH=.89-.48*frosting;
}
