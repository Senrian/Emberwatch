shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D metal:source_color,filter_linear_mipmap,repeat_enable;
uniform float night;
uniform float wet;
uniform int lamp_state=0;
varying flat float mat;
varying vec3 local;
void vertex(){
	mat=floor(COLOR.a*32.+.5);
	local=VERTEX;
}
void fragment(){
	int mode=int(mat);
	float detail=1.-smoothstep(22.,63.,length(VERTEX));
	vec3 tint=pow(max(vec3(.008),COLOR.rgb),vec3(2.21));
	float grime=detail*(texture(metal,UV*1.62).r-.367);
	float glow=.0;
	if(mode>=20){
		float lit=1.-step(.01,abs(float(mode-20-lamp_state)));
		float led=mix(1.,.633+.367*cos(351.*local.x)*cos(351.*local.y),detail);
		glow=lit*led*mix(2.42,1.78,night);
		tint*=lit*.76+.08;
	} else if(mode==10 || mode==11){
		glow=(mode==10?.57:.029)+night*3.31;
	}
	ALBEDO=tint*(1.+grime*.31)*(.97-.18*wet);
	METALLIC=mode==0?.387:.013;
	ROUGHNESS=mode==0?.54+.083*grime-.17*wet:.802-.144*wet;
	EMISSION=tint*glow;
}