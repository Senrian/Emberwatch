shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform float seconds=0.;
uniform float night=0.;
uniform float wet=0.;
uniform float enter_window=11.34;
instance uniform float delay=0.;
varying flat int code;
varying vec3 local;

float stroke(vec2 q,vec2 a,vec2 b,float r){
	vec2 d=b-a;
	float s=clamp(dot(q-a,d)/max(.0001,dot(d,d)),0.,1.);
	return 1.-smoothstep(r,r+.041,length(q-a-d*s));
}
int display_mask(int k){
	if(k==0)return 63;
	if(k==1)return 6;
	if(k==2)return 91;
	if(k==3)return 79;
	if(k==4)return 102;
	if(k==5)return 109;
	if(k==6)return 125;
	if(k==7)return 7;
	if(k==8)return 127;
	return 111;
}
float digit(vec2 p,int k){
	int mask=display_mask(k);
	float output_light=0.;
	if((mask&1)>0)output_light=max(output_light,stroke(p,vec2(-.26,.74),vec2(.26,.74),.086));
	if((mask&2)>0)output_light=max(output_light,stroke(p,vec2(.348,.65),vec2(.348,.11),.086));
	if((mask&4)>0)output_light=max(output_light,stroke(p,vec2(.348,-.11),vec2(.348,-.65),.086));
	if((mask&8)>0)output_light=max(output_light,stroke(p,vec2(-.26,-.74),vec2(.26,-.74),.086));
	if((mask&16)>0)output_light=max(output_light,stroke(p,vec2(-.348,-.65),vec2(-.348,-.11),.086));
	if((mask&32)>0)output_light=max(output_light,stroke(p,vec2(-.348,.11),vec2(-.348,.65),.086));
	if((mask&64)>0)output_light=max(output_light,stroke(p,vec2(-.26,0.),vec2(.26,0.),.086));
	return output_light;
}
float walker(vec2 p,float gait,float stride){
	float stride_x=gait*.28*stride;
	float lean=gait*.071;
	vec2 hip=vec2(-lean,-.145);
	vec2 shoulder=vec2(lean,.27);
	float light=1.-smoothstep(.133,.16,length(p-vec2(lean,.589)));
	light=max(light,stroke(p,hip,shoulder,.138));
	for(int j=0;j<2;j++){
		float side=j==0?-1.:1.;
		vec2 foot=vec2(side*(.143+stride_x),-.713);
		vec2 knee=.5*(hip+foot)+vec2(gait*.093,.0);
		vec2 hand=vec2(-side*(.363+stride_x*.26),-.086+gait*.178*side);
		vec2 elbow=vec2(side*.256,.177-gait*.123*side);
		light=max(light,stroke(p,hip,knee,.085));
		light=max(light,stroke(p,knee,foot,.075));
		light=max(light,stroke(p,shoulder,elbow,.07));
		light=max(light,stroke(p,elbow,hand,.067));
	}
	return light;
}
void vertex(){
	code=int(UV.x+.5);
	local=VERTEX;
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 col=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	float detail=1.-smoothstep(3.,14.,length(VERTEX));
	float rough=.49-.15*wet;
	if(code==108 || code==109){
		float t=mod(seconds+delay,60.);
		// Keep the pedestrian aspect flashing long enough to clear both
		// lanes after the last safe moment to start a 21.2 m crossing.
		bool go=t<26.;
		float remains=max(.01,(go?26.:60.)-t);
		int n=int(ceil(remains));
		vec3 tint=go?vec3(.035,.935,.361):vec3(1.,.051,.019);
		vec2 p=UV2*2.-1.;
		float grid=1.-smoothstep(.314,.481,length(fract(UV2*vec2(29.,code==108?29.:19.))-.5));
		float shape=0.;
		if(code==108){
			shape=walker(p,go?1.:0.,sin(t*7.85));
		}else{
			p.x*=2.78;
			if(n>=10)shape=digit(p+vec2(.849,0.),n/10);
			shape=max(shape,digit(p-vec2(n>=10?.849:0.,0.),n%10));
		}
		float pulse=go && t>enter_window ? mix(.31,1.,step(.0,sin(t*7.85))) : 1.;
		float led=shape*mix(1.,.33+.67*grid,detail)*pulse;
		col*=.331;
		col+=tint*led*.329;
		EMISSION=tint*led*mix(2.72,1.91,night);
		rough=.233;
	}else{
		float ribs=sin(local.z*392.+sin(local.x*37.))*sin(local.y*322.);
		col*=.977+ribs*.059*detail;
		METALLIC=code==2?.672:.221;
	}
	ALBEDO=col;
	ROUGHNESS=rough;
}
