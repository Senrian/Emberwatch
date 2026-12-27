shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
void vertex() {
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float t=TIME*1.71+world.x*.61+world.z*.34;
	float gust=.31+.24*sin(t)+.073*sin(2.17*t);
	VERTEX.x+=UV.y*gust*.52;
	VERTEX.z+=UV.y*(gust-.2)*.81;
	VERTEX.y+=UV.y*gust*gust*.46;
}
void fragment() {
	vec3 tint=COLOR.rgb;
	ALBEDO=tint*(.83+.17*smoothstep(.0,.057,UV.y));
	BACKLIGHT=tint*.25;
	ROUGHNESS=.84;
}