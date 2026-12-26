shader_type spatial;
render_mode cull_disabled;
varying float age;
void vertex(){
	vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	age=1.-UV.y;
	float wind=sin(pos.x*.47+pos.z*.29+TIME*1.55)+.28*sin(TIME*3.7+pos.z);
	float falloff=1.-smoothstep(24.,44.,distance(pos,CAMERA_POSITION_WORLD));
	VERTEX.x+=(.03+.077*wind)*age*age;
	VERTEX.y*=falloff;
	NORMAL=vec3(0.,1.,0.);
}
void fragment(){
	ALBEDO=COLOR.rgb*mix(.32,1.16,age);
	ROUGHNESS=.92;
	BACKLIGHT=ALBEDO*.32;
}
