shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back, depth_draw_never, blend_add;
uniform float seconds=.0;
uniform float flash=.0;
uniform float noon=.0;
varying vec4 branch;
varying vec3 direction_view;

void vertex(){
	branch=INSTANCE_CUSTOM;
	direction_view=normalize(MODELVIEW_MATRIX[1].xyz);
}

void fragment(){
	// A three-dimensional ion channel with a narrow bright core. The halo
	// lives in its outer tube, so the ridge can interrupt it at any depth.
	vec3 cross_section=VIEW-direction_view*dot(direction_view,VIEW);
	float chord=clamp(dot(NORMAL,cross_section)/max(.0001,length(cross_section)),.0,1.);
	float radial=max(.0,1.-chord*chord);
	float power=exp(-39.*radial)+.193*exp(-5.47*radial);
	float order=mix(branch.x,branch.y,UV.y);
	float visible=smoothstep(.0,.033,seconds-.044*order);
	float amount=visible*power*branch.z*flash;
	float range_m=length(VERTEX);
	amount*=exp(-range_m*.000248);
	vec3 tint=mix(vec3(.499,.623,1.),vec3(.781,.891,1.09),branch.w);
	ALBEDO=tint*(3.371+8.161*noon);
	ALPHA=clamp(amount*1.537,.0,1.);
}
