shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
varying vec2 xy;
void vertex(){
	xy=VERTEX.xy;
}
void fragment(){
	vec2 p=xy*2.;
	float r=length(p);
	float theta=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float rim=pow(1.-theta,2.2);
	float ring=pow(max(.0,cos(18.*r+4.2*theta)),12.);
	float sheen=exp(-51.*length(p+vec2(.42,-.36)));
	float flash=smoothstep(.08,.97,p.y+p.x*.71);
	vec3 blue=mix(vec3(.013,.042,.078),vec3(.094,.327,.32),theta);
	ALBEDO=blue+ring*vec3(.024,.044,.046)+rim*vec3(.169,.123,.39);
	METALLIC=.626;
	ROUGHNESS=.128;
	SPECULAR=.872;
	CLEARCOAT=.92;
	CLEARCOAT_ROUGHNESS=.08;
	EMISSION=vec3(.064,.226,.27)*(.137+flash)+vec3(.54,.92,1.)*sheen;
}
