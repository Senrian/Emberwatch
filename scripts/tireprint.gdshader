shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never;
uniform float now;
varying float age;
varying vec3 soil;
varying float stretch;
void vertex(){
	age=now-INSTANCE_CUSTOM.x;
	soil=INSTANCE_CUSTOM.yzw;
	stretch=length(MODEL_MATRIX[1].xyz);
}
void fragment(){
	float edge=abs(2.*UV.x-1.);
	float stamp=abs(fract(UV.y*stretch*9.+edge*.54)-.5);
	float groove=(1.-smoothstep(.245,.33,stamp))*(1.-smoothstep(.65,1.,edge));
	ALBEDO=soil;
	ROUGHNESS=.93;
	ALPHA=(.16+.40*groove)*(1.-smoothstep(7.,20.,age))*(1.-smoothstep(.73,1.,edge));
}
