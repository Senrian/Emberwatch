shader_type spatial;
render_mode cull_disabled;
void vertex(){
	float phase=MODEL_MATRIX[3].x*.423+MODEL_MATRIX[3].z*.702;
	float breeze=sin(TIME*1.473+phase)+.36*sin(TIME*2.221+phase*2.3);
	VERTEX.x+=breeze*VERTEX.y*VERTEX.y*.224;
	VERTEX.z+=.067*sin(phase+TIME)*VERTEX.y;
}
void fragment(){
	ALBEDO=COLOR.rgb*(1.03+.09*sin(UV.x*941.0+UV.y*406.0));
	ROUGHNESS=.84;
	SPECULAR=.18;
	NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz,.273));
	BACKLIGHT=ALBEDO*.31;
}
