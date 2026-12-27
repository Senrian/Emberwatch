shader_type spatial;
render_mode unshaded, cull_back;
uniform float depths[33];
uniform vec2 school=vec2(-1.,.0);
uniform float alert=.0;
float noise2d(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.12345,.1717,.1872));
	q+=dot(q,q.zyx+12.77);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 p=clamp(UV,vec2(.0),vec2(.99999));
	float index=p.x*32.;
	int i=int(index);
	float seabed=clamp(mix(depths[i],depths[i+1],fract(index))/36.,.0,.99);
	float noise=noise2d(floor(p*vec2(318.,214.)));
	float under=smoothstep(-.004,.01,p.y-seabed);
	float line=1.-smoothstep(.003,.021,abs(p.y-seabed));
	vec3 tone=mix(vec3(.007,.098,.11),vec3(.004,.018,.057),p.y);
	tone*=.74+.318*noise;
	tone=mix(tone,vec3(.188,.141,.044)*(.69+.461*noise),under);
	tone+=vec3(.337,.748,.331)*line;
	vec2 tick=fract(p*vec2(8.,6.));
	float grid=1.-smoothstep(.006,.034,min(tick.x,tick.y));
	tone+=vec3(.012,.055,.045)*grid;
	if(school.x>=.0){
		for(int j=0;j<5;j++){
			vec2 q=p-school-vec2(.032*sin(float(j)*4.9),float(j)*.041);
			float arc=abs(q.y-q.x*q.x*17.);
			tone+=vec3(.752,.234,.012)*(1.-smoothstep(.006,.019,arc))*(1.-smoothstep(.022,.056,abs(q.x)));
		}
	}
	float w=1.-smoothstep(.0,.063,abs(p.x-fract(TIME*.77)));
	tone+=vec3(.014,.103,.056)*w;
	tone+=vec3(.29,.038,.012)*alert*smoothstep(.935,.951,p.y);
	ALBEDO=tone;
}
