shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix, fog_disabled;
uniform vec3 tint : source_color = vec3(.36,.91,.713);
uniform float tick;
varying vec3 loc;
varying float solid;
varying float paper;
void vertex(){
	loc=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	solid=INSTANCE_CUSTOM.r;
	paper=INSTANCE_CUSTOM.g;
}
void fragment(){
	float edge=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
	float outline=1.-smoothstep(.0,.026,edge);
	float scan=pow(.5+.5*cos(4.8*loc.y-3.25*tick),7.);
	float grid=1.-smoothstep(.01,.066,min(abs(fract(loc.x)-.5),abs(fract(loc.z)-.5)));
	ALBEDO=tint*(.86+solid*.76+scan*.43+paper*.42);
	ALPHA=min(.91,.072+solid*.69+.29*outline+.131*scan+.21*paper*grid);
}
