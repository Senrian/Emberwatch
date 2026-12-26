shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX*=length(MODEL_MATRIX[0].xyz);
}
void fragment(){
	vec2 d=UV*2.-1.;
	float wisps=sin(UV.y*18.+sin(UV.x*13.+TIME*.317))*sin(UV.x*17.+UV.y*3.-TIME);
	ALBEDO=COLOR.rgb;
	ALPHA=pow(1.-smoothstep(.0,1.,length(d)),1.741)*COLOR.a*(.82+.18*wisps);
}
