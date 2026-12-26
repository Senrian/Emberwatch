shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float vigour=0.;
uniform float night=0.;
uniform sampler2D whorls : source_color, repeat_enable, filter_linear_mipmap;
varying float phase;
void vertex(){
	phase=MODEL_MATRIX[3].x*.28+MODEL_MATRIX[3].z*.45;
	vec3 horizontal=normalize(vec3(INV_VIEW_MATRIX[0].x,.0,INV_VIEW_MATRIX[0].z));
	float v=1.-UV.y;
	VERTEX.x+=v*v*(.36+.21*sin(TIME*.83+phase+v*3.6));
	VERTEX.y+=v*.119*sin(TIME*.75+phase*.98);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(horizontal,0.),vec4(0.,1.,0.,0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float t=TIME*(.058+vigour*.054)+phase;
	float v=1.-UV.y;
	vec2 q=UV*vec2(.58,.79)+vec2(phase*.051,t);
	float a=texture(whorls,q).r;
	float b=texture(whorls,q*2.+vec2(-.2,t*.65)).r;
	float k=.5+.125*sin(phase+v*3.+t*7.)+.36*(a-.45)+.19*(b-.45);
	float r=abs(UV.x-k);
	float body=1.-smoothstep(.03,.18+.32*v,r);
	body*=smoothstep(.0,.18,v)*(1.-smoothstep(.18,.99,v));
	float feather=smoothstep(.268,.68,a*.62+b*.44);
	float near_fade=smoothstep(.42,1.86,length(VERTEX));
	ALBEDO=mix(vec3(.78,.85,.84),vec3(.236,.451,.466),night);
	ALPHA=body*near_fade*feather*(.247+.139*vigour);
}
