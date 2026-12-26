shader_type spatial;
render_mode cull_disabled;
varying vec3 tint;
varying float tip;
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 plant=MODEL_MATRIX[3].xyz;
	float breeze=sin(dot(world.xz,vec2(.897,.463))-TIME*1.681)+.43*sin(world.x*2.54+world.z*3.544+TIME*2.117);
	float sway=sin(plant.x*.437-plant.z*.213+TIME*.863)*.42+.79;
	tip=clamp(UV.y,0.,1.);
	float flex=tip*tip*.049*breeze*sway;
	VERTEX.x+=flex;
	VERTEX.z+=flex*.453;
	VERTEX.y-=abs(flex)*.176;
	tint=pow(max(vec3(.0),COLOR.rgb),vec3(2.24))*vec3(.69,.817,.71);
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	float vein=1.-smoothstep(.011,.069,abs(UV.x-.5));
	float dry=.369+.61*pow(tip,.657);
	ALBEDO=tint*(dry+.117*vein);
	ROUGHNESS=.826;
	BACKLIGHT=tint*.197;
}
