shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy*=length(MODEL_MATRIX[0].xyz);
}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float f=.84+.16*sin(4.51*p.x+3.05*p.y+1.31*TIME);
	ALBEDO=vec3(.639,.724,.781);
	ALPHA=COLOR.a*f*(1.-smoothstep(.028,1.,length(p)));
}
