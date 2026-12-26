shader_type spatial;
render_mode cull_disabled;
uniform sampler2D base:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D detail:hint_normal,filter_linear_mipmap_anisotropic;
uniform int kind=0;
void fragment(){
	vec3 tex=texture(base,UV).rgb;
	float x=abs(UV2.x);
	float y=UV2.y;
	float z=COLOR.r-.5;
	float value=dot(tex,vec3(.3,.56,.14));
	vec3 dye=kind==0?vec3(.081,.128,.131):vec3(.114,.078,.028);
	if(kind==3) dye=vec3(.245,.096,.041);
	float coat=smoothstep(.808,.932,y);
	if(kind==0 || kind==3){
		tex=mix(tex,vec3(.023,.026,.037)*(.44+value*1.54),smoothstep(.086,.19,y)*(1.-smoothstep(.52,.614,y)));
	}
	if(kind==1){
		float collar=smoothstep(.071,.32,value)*coat;
		tex=mix(tex,vec3(.069,.084,.073)*value,collar);
	}
	if(kind!=1){
		vec3 felt=dye*clamp(pow(max(.0001,value),.714)*(kind==0?3.23:1.47),.18,1.81);
		float zip=(1.-smoothstep(.003,.007,x))*smoothstep(.002,.092,z)*smoothstep(.924,.952,y);
		float tooth=step(.5,fract(y*157.))*(1.-smoothstep(.001,.003,x));
		felt=mix(felt,vec3(.009+tooth*.109),zip);
		tex=mix(tex,felt,coat);
	}
	ALBEDO=tex;
	ROUGHNESS=.84;
	SPECULAR=.28;
	NORMAL_MAP=texture(detail,UV).rgb;
}
