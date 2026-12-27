shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D stone: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D iron: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D clefts: hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=VERTEX;
	n=NORMAL;
}
void fragment(){
	vec3 up=normalize(n);
	if(up.y<.0){up=-up;}
	vec3 axis=pow(abs(up),vec3(3.2));
	axis/=max(.0001,axis.x+axis.y+axis.z);
	vec2 f=p.xy;
	vec2 g=p.zy;
	vec2 h=p.xz;
	vec3 base=texture(stone,h*.38).rgb*axis.y+texture(stone,f*.48).rgb*axis.z+texture(stone,g*.48).rgb*axis.x;
	vec3 deposit=texture(iron,h*.279+vec2(.0,p.y*.17)).rgb;
	vec2 channels=texture(clefts,h*.56+p.y*.34).xy-.5;
	float layer=UV.y*302.+p.y*47.+(base.g-.27)*7.+channels.g;
	float salts=.36+.57*smoothstep(.23,.46,base.r+.31*channels.y+.086*sin(layer));
	float lichen=(1.-smoothstep(.2,.59,p.y))*smoothstep(.064,.37,deposit.g*1.24);
	vec3 rim=mix(vec3(.206,.173,.138),vec3(.764,.682,.528),salts);
	vec3 weathered=mix(deposit,base,.47)*vec3(.69,.81,.76);
	vec3 body=mix(weathered,rim,smoothstep(.23,.68,p.y)*(.791+.099*cos(layer)));
	float wet=smoothstep(.37,.71,p.y);
	ALBEDO=mix(body,vec3(.082,.132,.068),lichen*.68)*(.63+base.g*.89);
	ROUGHNESS=mix(.763,.24,wet);
	SPECULAR=.23+.34*wet;
	NORMAL=mat3(VIEW_MATRIX)*normalize(up+.51*vec3(channels.x,.0,channels.y));
}
