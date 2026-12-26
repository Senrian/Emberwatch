shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D weathering : source_color,filter_linear_mipmap_anisotropic,repeat_enable;

// Hard parts keep independent axes, but share a weathered material.
// UV2 is metric; UV is the original primitive's seam coordinate.
void fragment(){
	vec3 stains=texture(weathering,UV2).rgb;
	float grime=clamp((stains.r-stains.b)*1.43,0.,1.);
	float worn=smoothstep(.29,.89,grime);
	vec2 q=min(UV,1.-UV);
	float edge=1.-smoothstep(.0,.036,min(q.x,q.y));
	vec3 paint=pow(COLOR.rgb,vec3(2.2))*(.71+.427*stains.g+.123*stains.r);
	vec3 bare=vec3(.182,.157,.123);
	vec3 rust=vec3(.154,.058,.018);
	float code=floor(COLOR.a*255.+.5);
	float alloy=floor(code/16.)/15.;
	float rough=mod(code,16.)/15.;
	ALBEDO=mix(mix(paint,rust,.314*worn),bare,smoothstep(.37,.92,edge)*(.273+.698*worn));
	METALLIC=mix(alloy,.78,edge*.69)*(1.-.46*worn);
	ROUGHNESS=clamp(rough+.24*worn-.057*edge,.19,.89);
}
