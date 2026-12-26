shader_type spatial;
varying vec3 base;
varying vec3 local;
void vertex(){
	base=COLOR.rgb;
	local=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}
void fragment(){
	vec2 uv=local.xz+vec2(0.,local.y);
	vec2 weave=uv*374.;
	float fiber=.897+.064*cos(weave.x)*sin(weave.y);
	uv*=58.;
	float dotwork=cos(uv.x+uv.y)*cos(uv.x-uv.y);
	float stroke=1.-smoothstep(.011,.097,abs(dotwork-.021));
	float embroidery=smoothstep(.86,.973,abs(dotwork));
	ALBEDO=mix(base,vec3(.623,.311,.089),stroke*.33+embroidery*.53)*fiber;
	ROUGHNESS=.877;
	RIM=.29;
	RIM_TINT=.65;
}
