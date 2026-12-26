shader_type spatial;
render_mode cull_disabled;
uniform sampler2D original:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D grain:hint_normal,filter_linear_mipmap_anisotropic;
void fragment(){
	vec3 t=texture(original,UV).rgb;
	float y=dot(t,vec3(.267,.682,.051));
	float cloth=smoothstep(.019,.077,y);
	float pink=smoothstep(.016,.093,t.b-t.g);
	vec3 weave=mix(vec3(.158,.106,.057),vec3(.061,.104,.119),pink);
	ALBEDO=mix(t,weave*clamp(3.42*pow(y,.747),.21,1.59),cloth);
	SPECULAR=.183;
	ROUGHNESS=.87;
	NORMAL_MAP=texture(grain,UV).rgb;
}
