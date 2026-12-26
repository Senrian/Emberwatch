shader_type spatial;
render_mode cull_disabled;
uniform sampler2D canopy: source_color, filter_linear_mipmap, repeat_disable;
void vertex(){
	float h=length(MODEL_MATRIX[1].xyz);
	vec3 look=normalize(INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz);
	vec3 across=normalize(cross(vec3(0.,1.,0.),look));
	vec3 top=mix(vec3(0.,1.,0.),cross(look,across),smoothstep(.34,1.,abs(look.y))*.79);
	vec3 p=MODEL_MATRIX[3].xyz+across*VERTEX.x*h+top*VERTEX.y*h;
	VERTEX=(VIEW_MATRIX*vec4(p,1.)).xyz;
	MODELVIEW_MATRIX=mat4(1.0);
	NORMAL=mat3(VIEW_MATRIX)*normalize(vec3(.21,.92,.32));
}
void fragment(){
	vec4 c=texture(canopy,UV);
	float edge=smoothstep(0.,1.,1.-UV.y);
	ALBEDO=c.rgb*mix(vec3(.48,.52,.55),vec3(.88,.95,1.),edge);
	ALPHA=c.a;
	ALPHA_SCISSOR_THRESHOLD=.32;
	ROUGHNESS=.94;
	SPECULAR=.08;
}
