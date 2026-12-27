shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform float wet = .0;
uniform float night = .0;
instance uniform float seated = .0;
instance uniform vec2 cleared = vec2(.0);
varying vec3 local;
varying vec2 tex;
float noise(vec2 p){
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	v+=dot(v,v.yzx+17.71);
	return fract((v.x+v.y)*v.z);
}
void vertex(){
	local=VERTEX;
	tex=vec2(abs(NORMAL.x)>abs(NORMAL.z)?local.z:local.x,local.y);
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	float grazing=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	float beads=.0;
	float film=.0;
	if(wet>.018 && length(VERTEX)<11.){
		vec2 q=tex*vec2(121.,106.);
		q.y+=TIME*1.36;
		vec2 cell=floor(q);
		float r=noise(cell+19.);
		vec2 off=fract(q)-vec2(.24+.52*noise(cell),.29+.421*r);
		float d=length(off*vec2(1.37,.93));
		beads=(1.-smoothstep(.11,.233,d))*step(1.-wet*.498,r);
		float phase=tex.x*34.;
		float seed=noise(vec2(floor(phase),1.));
		float path=abs(fract(phase)-.483-.07*sin(tex.y*14.+seed*41.));
		film=(1.-smoothstep(.014,.075,path))*step(.667,seed)*(1.-smoothstep(.0,.391,fract(tex.y*2.+TIME*(.64+seed)+seed*12.)));
		// A broad, briefly clear sector follows each real wiper.
		if(cleared.x>.5 && local.z<-.552){
			bool van=cleared.x>2.5;
			bool bus=cleared.x>1.5 && !van;
			float clean=.0;
			for(int j=0;j<2;j++){
				float pivot=bus?(j==0?-.114:.868):(j==0?.012:.648);
				vec2 delta=vec2(local.x-pivot,bus?local.y-1.108:(local.y-.916)*1.596);
				if(van)delta=vec2(local.x-(j==0?.037:.714),(local.y-1.211)*1.085);
				float a=bus?atan(-delta.x,delta.y):atan(delta.y,-delta.x);
				float d=length(delta);
				float limit=bus?1.182:(van?.724:.679);
				float swept=smoothstep(bus?-.201:-.009,bus?-.172:.021,a)*(1.-smoothstep(bus?1.309:1.436,bus?1.343:1.478,a));
				float span=smoothstep(bus?.337:.146,bus?.379:.172,d)*(1.-smoothstep(limit-.021,limit+.013,d));
				clean=max(clean,swept*span*(.674+.326*(1.-smoothstep(.0,.229,abs(a-cleared.y)))));
			}
			beads*=1.-clean;
			film*=1.-clean;
		}
		NORMAL=normalize(NORMAL+vec3(off*beads*.272,.0));
	}
	vec3 tint=pow(max(COLOR.rgb,vec3(.01)),vec3(2.2));
	ALBEDO=mix(tint,vec3(.61,.74,.78),beads*.378+film*.146);
	METALLIC=.162;
	ROUGHNESS=.114+wet*.046+beads*.116;
	ALPHA=clamp((.412+.357*grazing-.09*night)*(1.-seated*.821)+beads*.317+film*.196,.037,.776);
}
