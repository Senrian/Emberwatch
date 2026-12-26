shader_type spatial;
render_mode cull_disabled;
uniform sampler2D corrugation : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D powder : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world;
varying vec3 n;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 uv=world.xz;
	vec3 stain=texture(corrugation,uv*.402).rgb;
	vec3 snow=texture(powder,uv*.34).rgb;
	float cover=smoothstep(.102,.214,stain.r*.42+snow.g*.116+sin(uv.x*3.1)*.032+sin(uv.y*2.13)*.071+.03);
	float coats=smoothstep(.42,.93,abs(n.y))*cover;
	vec3 metal=vec3(.043,.095,.083)+stain*vec3(.17,.235,.181);
	ALBEDO=mix(metal,snow*vec3(.87,.924,.99),coats);
	ROUGHNESS=mix(.52,.927,coats);
	METALLIC=.42*(1.-coats);
}
