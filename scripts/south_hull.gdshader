shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cedar: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D oxidation: source_color, filter_linear_mipmap,repeat_enable;
uniform vec3 paint: source_color=vec3(.13,.33,.33);
uniform vec3 belt: source_color=vec3(.84,.68,.46);
varying vec3 positions;
void vertex(){
	positions=VERTEX;
}
void fragment(){
	vec3 old=texture(oxidation,UV*vec2(2.75,1.361)).rgb;
	vec3 grain=texture(cedar,UV*vec2(.88,2.89)).rgb;
	float water=1.-smoothstep(-.11,.043,positions.y-.083*old.r);
	float upper=smoothstep(.734,.751,UV.y+.029*old.r);
	float band=step(abs(UV.y-.657),.022)+step(abs(UV.y-.891),.038);
	float wear=smoothstep(.386,.721,old.r+grain.g*.409);
	vec3 shade=mix(paint,belt,upper);
	shade=mix(shade,paint*.146,clamp(band,0.,1.));
	shade=mix(shade,old*vec3(.533,.387,.246),wear*.713);
	shade=mix(shade,vec3(.139,.039,.023),water*.782);
	float caulk=smoothstep(.929,.988,fract(UV.y*12.77+grain.r*.093));
	ALBEDO=shade*(grain*.817+.642)*(1.-caulk*.44);
	ROUGHNESS=mix(.597,.292,water)+.114*old.r;
	METALLIC=.171;
	if(!FRONT_FACING)NORMAL=-NORMAL;
}
