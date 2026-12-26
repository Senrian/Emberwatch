shader_type spatial;
render_mode cull_disabled;
uniform sampler3D grain : filter_linear, repeat_enable;
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 point;

vec2 cell(vec2 p){
	vec3 p3=fract(p.xyx*vec3(.1031,.1030,.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.xx+p3.yz)*p3.zy);
}

float cracks(vec2 uv){
	vec2 p=floor(uv);
	vec2 f=fract(uv);
	float first=3.;
	float second=3.;
	for(int i=-1;i<=1;i++){
		for(int j=-1;j<=1;j++){
			vec2 k=vec2(float(i),float(j));
			vec2 delta=k+.16+.68*cell(k+p)-f;
			float d=dot(delta,delta);
			second=min(second,max(first,d));
			first=min(first,d);
		}
	}
	return sqrt(second)-sqrt(first);
}

void vertex(){point=VERTEX;}
void fragment(){
	float seed=COLOR.b;
	bool pebble=COLOR.g>.8;
	bool endgrain=COLOR.g>.19 && !pebble;
	vec3 local=point*vec3(10.,12.,9.)+seed*27.;
	vec3 wobble=texture(grain,local/48.).rgb-.5;
	vec3 fine=texture(grain,local*6.74/48.).rgb-.5;
	vec2 uv=UV+vec2(seed*4.,0.);
	vec3 tree=texture(bark,uv*2.71).rgb;
	float line=cracks(uv*vec2(42.,pebble?30.:10.)+.32*wobble.xy+.21*fine.gb);
	float vein=(1.-smoothstep(.003,.056+.024*wobble.x,line))*smoothstep(-.41,.09,fine.x+.78*wobble.g);
	float pulse=.56+.43*sin(2.8*TIME+seed*31.+2.1*wobble.x);
	float heat=COLOR.r+.635*wobble.z+.263*fine.r+.063*pulse;
	if(!pebble) heat-=.42*smoothstep(.15,.922,length(point.xz))+.18*smoothstep(.33,.95,point.y);
	vec3 wood=tree*vec3(.69,.48,.36);
	if(endgrain){
		float rings=sin(385.*length(UV)+1.6*wobble.r+fine.r);
		wood=vec3(.18,.084,.041)*(.81+.19*rings+.31*fine.r);
	}
	float charred=smoothstep(.31,.77,heat);
	float ash=smoothstep(-.02,.52,wobble.g+fine.b*.57);
	vec3 coal=vec3(.009,.006,.005)*(.79+.68*fine.r)+vec3(.042,.034,.025)*ash*ash;
	ALBEDO=mix(wood,coal,charred)*(1.-vein*.81);
	ROUGHNESS=.97;
	SPECULAR=.06;
	float ember=smoothstep(.72,1.26,heat)*(.32+.39*pulse);
	float flash=vein*smoothstep(.32,1.03,heat)*(.58+.42*pulse);
	float hot=ember+1.09*flash;
	EMISSION=vec3(2.9,.039,.001)*hot+vec3(3.2,1.13,.036)*pow(min(1.35,hot),3.);
}
