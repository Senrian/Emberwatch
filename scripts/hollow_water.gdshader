shader_type spatial;
render_mode cull_disabled,depth_draw_never,unshaded,blend_add;
uniform float energy=.0;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float noise=sin(pos.x*13.+pos.y*1.33+sin(pos.z*5.-TIME*.496));
	float edge=abs(dot(NORMAL,VIEW));
	float crossing=1.-smoothstep(1.18,2.89,length(CAMERA_POSITION_WORLD-pos));
	float fade=smoothstep(.0,.34,UV.y)*(1.-smoothstep(.78,1.,UV.y));
	ALBEDO=vec3(.57,.73,.799)*(.83+.13*noise+.07*sin(TIME*1.06+pos.z*7.41));
	ALPHA=energy*edge*fade*.061*(1.-crossing*.47);
}
