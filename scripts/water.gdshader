shader_type spatial;
render_mode cull_disabled, depth_draw_always, ambient_light_disabled, fog_disabled;

// The coast survey, sailing draft, cork and swimming controller all use -8 metres.
uniform sampler2D elevation : filter_linear, repeat_disable;
uniform sampler2D east : filter_linear, repeat_disable;
uniform sampler2D sunroad : filter_linear, repeat_disable;
float ocean_floor(vec2 p){
	if (p.x>=14336.) return textureLod(sunroad,(p-vec2(14334.,-4098.))/vec2(6148.,11268.),0.).r;
	if ((p.x>4096. && p.y>=-1024.) || (p.y>4096. && p.x>=0.))
		return textureLod(east,(p+vec2(2.,1026.))/vec2(14340.,8196.),0.).r*4.;
	return textureLod(elevation,(p+4098.)/8196.,.0).r;
}
// RG = surface slopes. B = torn froth. A = intensity of bent rays on the bottom.
uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;
uniform sampler2D zbuf : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D noon : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stars : source_color, filter_linear_mipmap, repeat_enable;

uniform float rain=0.;
uniform float wave_clock=0.;
uniform bool economy=false;
uniform vec3 solar=vec3(.8,.6,0.);
uniform vec3 phases=vec3(1.,0.,0.);
uniform vec3 sky_tint=vec3(1.);
uniform vec3 mist=vec3(.31,.43,.58);
// Linear horizon radiance at ~3.6 degrees, already adjusted by the sky.
// A negative value keeps the old sky usable until atmosphere has updated.
uniform vec3 horizon=vec3(-1.);
uniform float mist_density=.00044;
uniform float cloud=0.;
uniform float sky_power=.54;
uniform vec4 lure;
uniform vec4 quay; // deck centre X, first pile Z, boarding gap Z and last pile offset
uniform vec4 trail[4];
varying vec3 world;
varying vec2 roll;
varying vec3 sunlight;

// Keep enough vertices near the camera for a boat to sit on the wave that drives it.
// The outer rows expand cubically out to the full horizon. No second ocean or seam.
void vertex() {
	vec2 q=VERTEX.xz/3900.;
	vec2 xy=CAMERA_POSITION_WORLD.xz+q*(56.+3844.*q*q);
	VERTEX.xz=xy-MODEL_MATRIX[3].xz;
	float a=wave_clock*1.34+xy.x*.17+xy.y*.11;
	float b=.83*wave_clock+xy.y*.41-xy.x*.14;
	float c=dot(xy,vec2(.79,.25))+wave_clock*1.95;
	float d=length(xy-CAMERA_POSITION_WORLD.xz);
	vec3 fade=1.-smoothstep(vec3(157.,62.,21.),vec3(350.,166.,72.),vec3(d));
	VERTEX.y=dot(vec3(.075*sin(a),.039*sin(b),.0125*sin(c)),fade);
	if(lure.w>.001)VERTEX.y*=mix(.14,1.,smoothstep(.15,1.12,distance(xy,lure.xy)));
	world=vec3(xy.x,VERTEX.y+MODEL_MATRIX[3].y,xy.y);
	roll=-vec2(.01275,.00825)*cos(a)-vec2(-.00546,.01599)*cos(b)-vec2(.0099,.0031)*cos(c);
}

vec2 hash2(vec2 p) {
	vec3 r=fract(p.xyx*vec3(.1031,.103,.0973));
	r+=dot(r,r.yzx+33.33);
	return fract((r.xx+r.yz)*r.zy);
}

vec2 drops(vec2 uv,float t) {
	vec2 seed=hash2(floor(uv));
	vec2 off=fract(uv)-.5-(seed-.5)*.36;
	float age=fract(t+seed.x+.23*seed.y);
	float r=length(off);
	float wave=(r-age*.311)*91.;
	return off/(r+.001)*sin(wave)*exp(-.064*wave*wave)*(1.-age)*smoothstep(0.,.17,age)*(.436+.86*seed.y);
}

vec2 crest(vec2 pos,vec4 wake) {
	vec2 off=pos-wake.xy;
	float dist=length(off);
	float phase=(dist-wake.z*1.37)*22.;
	return off/max(.033,dist)*wake.w*sin(phase)*exp(-.017*phase*phase);
}

vec3 atmosphere(vec3 v,float roughness) {
	vec2 uv=vec2(atan(v.x,-v.z)/TAU,acos(clamp(v.y,0.,1.))/PI);
	vec3 sky=vec3(0.);
	if(phases.x>.001)sky+=phases.x*textureLod(noon,uv,roughness).rgb;
	if(phases.y>.001)sky+=phases.y*textureLod(dusk,uv,roughness).rgb*vec3(1.11,.864,.697);
	if(phases.z>.001)sky+=phases.z*textureLod(stars,uv,roughness).rgb*vec3(.63,.81,1.22);
	sky=min(sky,vec3(2.7));
	vec3 gray=vec3(.46,.57,.64)*(1.-.78*phases.z-.31*phases.y);
	return mix(sky,gray,cloud*.91)*sky_power;
}

// Walk the projected reflected ray. Reverse Z is linear in screen coordinates
// along this segment. Reject foreground geometry in front of the water point.
vec3 reflection(vec3 fallback,vec3 ray,mat4 projection,mat4 view,vec2 uv,float depth) {
	vec4 endp=projection*vec4(mat3(view)*ray,0.);
	if(endp.w<=.01)return fallback;
	vec2 delta=endp.xy*(.5/endp.w)+.5-uv;
	// Flatten only the lateral component that would leave the frame.
	// This keeps the reflected mountain at both borders of a wide view.
	if(horizon.x>=0.)delta.x=clamp(delta.x,.00043-uv.x,.99957-uv.x);
	float zd=endp.z/endp.w-depth;
	float prev=0.;
	float hit=-1.;
	float zscene=0.;
	float gap=0.;
	int count=economy?7:14;
	for(int i=1;i<=count;i++) {
		float a=float(i)/float(count);
		float u=a*a*.9999;
		vec2 q=uv+delta*u;
		if(any(greaterThan(abs(q-.5),vec2(.5))))break;
		float b=textureLod(zbuf,q,0.).r;
		if(b>depth+zd*u && b<depth*.9995){
			hit=u;
			zscene=b;
			break;
		}
		prev=u;
	}
	if(hit<0.) {
		// Water rays that leave the viewport can still see clear sky.
		// Extend only unobstructed sky samples, never the foreground coast.
		vec2 edge=clamp(uv+delta,vec2(.001),vec2(.999));
		if (horizon.x>=0. && textureLod(zbuf,edge,0.).r<1e-9) {
			float trust=1.-smoothstep(.007,.137,length(uv+delta-edge));
			return mix(fallback,textureLod(scene,edge,0.).rgb,trust);
		}
		return fallback;
	}
	for(int j=0;j<3;j++) {
		float u=(prev+hit)*.5;
		float b=textureLod(zbuf,uv+delta*u,0.).r;
		if(b>depth+zd*u && b<depth*.9995){
			hit=u;
			zscene=b;
		}else prev=u;
	}
	vec2 q=uv+delta*hit;
	vec2 margin=.5-abs(q-.5);
	gap=abs(zscene-(depth+zd*hit))/max(depth,.000001);
	float fade=smoothstep(0.,.032,horizon.x>=0.?margin.y:min(margin.x,margin.y))*(1.-smoothstep(.09,.34,gap));
	if(horizon.x>=0. && zscene<1e-9)fade=1.;
	return mix(fallback,textureLod(scene,q,0.).rgb,fade);
}

void fragment() {
	float t=wave_clock;
	vec2 xz=world.xz;
	vec3 to_eye=CAMERA_POSITION_WORLD-world;
	float d=max(length(to_eye),.01);
	vec3 eye=to_eye/d;
	float sea=smoothstep(751.,855.,xz.y);
	float ht=ocean_floor(xz);
	float basin=max(world.y-ht,0.);
	float z=textureLod(zbuf,SCREEN_UV,0.).r;
	float zfar=-PROJECTION_MATRIX[2].z;
	float path=max(d*((FRAGCOORD.z-zfar)/max(.00000001,z-zfar)-1.),0.);
	float day=1.-phases.z;
	float close=1.-smoothstep(19.,88.,d);
	float swell=.76+.44*sea+.32*rain;
	vec4 long_wave=texture(ripple,xz*.0208+vec2(.029,.011)*t);
	vec4 short_wave=texture(ripple,xz.yx*.081+vec2(-.036,.074)*t);
	vec2 slope=(long_wave.rg-.5)*.151+(short_wave.gr-.5)*.184;
	slope*=1.-smoothstep(76.,676.,d)*.63;
	slope+=roll*.84*(1.-smoothstep(48.,197.,d));
	float offshore=smoothstep(48.,374.,d)*(1.-smoothstep(880.,2100.,d));
	vec2 broad=texture(ripple,xz*.00462+vec2(.008,.003)*t).rg-.5;
	slope+=broad*.235*offshore;
	vec4 capillary=vec4(.5);
	float spray=0.;
	if(close>0.) {
		capillary=texture(ripple,xz*vec2(.293,-.281)-vec2(.117,.032)*t);
		slope+=(capillary.rg-.5)*(.116*close);
		if(rain>.001) {
			vec2 impacts=drops(xz*2.1,t*1.51)+drops(xz*2.4+7.97,t*1.21);
			float visible_rain=rain*(1.-smoothstep(8.,39.,d));
			spray=max(0.,length(impacts)-.087)*.138*visible_rain;
			slope+=visible_rain*impacts*.142;
		}
		if(lure.w>.001) {
			vec2 v=xz-lure.xy;
			float r=length(v);
			slope+=v/max(.025,r)*sin(r*68.-t*13.)*lure.w*exp(-r*3.7);
		}
		for(int i=0;i<4;i++) {
			if(trail[i].w>.001){
				vec2 wet=crest(xz,trail[i]);
				slope+=wet;
				spray+=length(wet)*.31;
			}
		}
	}
	slope*=swell;
	vec3 n=normalize(vec3(slope.x,1.,slope.y));
	vec3 dir=reflect(-eye,n);
	float facing=clamp(dot(n,eye),0.,1.);
	float fr=.035+.91*pow(1.-facing,4.35);
	float thin=1.-smoothstep(1.1,8.6,basin);
	vec3 shallow=mix(vec3(.081,.126,.072),vec3(.052,.171,.148),sea);
	vec3 deep=mix(vec3(.014,.038,.036),vec3(.008,.044,.074),sea);
	float pearl=(1.-smoothstep(254.,538.,length(xz-vec2(-1480.,3548.))))*sea;
	shallow=mix(shallow,vec3(.141,.417,.433),pearl);
	deep=mix(deep,vec3(.018,.124,.198),pearl);
	vec3 body=mix(deep,shallow,thin*.81);
	body*=1.+.22*(long_wave.a-.39);
	body=mix(body,vec3(.023,.058,.068),cloud*.39);
	vec3 direct=body*.35;
	body*=sky_tint;
	if(path<37. && d<302.) {
		vec2 jitter=mat3(VIEW_MATRIX)[0].xy*slope.x+mat3(VIEW_MATRIX)[2].xy*slope.y;
		vec2 texel=SCREEN_UV+jitter*min(path*.021,.111)*close;
		float rz=textureLod(zbuf,texel,0.).r;
		if(rz>=FRAGCOORD.z)texel=SCREEN_UV;
		vec3 floor_color=textureLod(scene,texel,0.).rgb;
		vec3 transmission=exp(-min(path,37.)*mix(vec3(.565,.263,.329),vec3(.61,.258,.187),sea));
		transmission*=1.-smoothstep(100.,302.,d);
		float lens=capillary.a*.73+short_wave.a*.41-.41;
		float strength=day*(1.-rain)*smoothstep(.05,.7,path)*(1.-smoothstep(1.,8.,path));
		floor_color*=1.+lens*1.59*strength;
		body=mix(body,floor_color,transmission);
		direct*=1.-transmission;
	}
	vec3 sky=atmosphere(dir,2.43+2.87*smoothstep(200.,1350.,d));
	if(horizon.x>=0.) {
		// The legacy sunset panorama has a different horizon brightness
		// and sun azimuth. Match the actual scatter before leaving SSR.
		vec3 clear=mix(mist,horizon,smoothstep(-.007,.064,dir.y));
		sky=mix(clear,sky,smoothstep(.126,.733,dir.y));
	}
	float trace_limit=horizon.x>=0. && !economy?862.:484.;
	if(d<trace_limit && eye.y<.79 && eye.y>0.) {
		vec3 ideal=vec3(-eye.x,eye.y,-eye.z);
		vec3 reflected=normalize(mix(ideal,dir,.31+.13*sea));
		reflected.y=max(.008,reflected.y);
		vec3 traced=reflection(sky,reflected,PROJECTION_MATRIX,VIEW_MATRIX,SCREEN_UV,FRAGCOORD.z);
		float weight=(1.-smoothstep(.55,.79,eye.y))*(1.-smoothstep(.471*trace_limit,trace_limit,d));
		sky=mix(sky,traced,weight);
	}
	// Small sun glints travel with the slope field. Diffuse clouds suppress both lobes.
	float axis=max(0.,dot(dir,solar));
	vec3 gold=mix(vec3(1.,.86,.64),vec3(1.,.482,.17),phases.y);
	float brightness=pow(axis,148.)*.133+pow(axis,912.)*.47+pow(axis,5278.)*3.61;
	sunlight=gold*brightness*(.39+fr)*day*(1.-.97*cloud);

	// Rippling lace at beaches and splash lines around visible submerged objects.
	float front=.183*sin(xz.x*.373+xz.y*.531+t*1.71)+short_wave.b*.24;
	float reach=min(basin,path*.59);
	float contact=1.-smoothstep(.036,.32+sea*.39,reach+front*.23);
	float surge=1.-smoothstep(.28,.97+sea*.58,basin+front*.85);
	float lattice=capillary.b*.59+short_wave.b*.41;
	float foam=contact*smoothstep(.23,.69,lattice)*(.33+.45*sea);
	foam+=surge*smoothstep(.49,.81,lattice)*(.21+.29*sea);
	foam*=.459+.57*long_wave.b;
	if(sea>.01 && basin<10. && d<360.){
		// Convert bottom depth into an approximate distance along the foreshore.
		// A breaker moving over a gentle beach should travel further than at a bluff.
		vec2 per=vec2(4.,0.);
		float incline=length(vec2(ocean_floor(xz+per.xy)-ht,ocean_floor(xz+per.yx)-ht))*.25;
		float margin=basin/clamp(incline,.29,1.57);
		float surf=1.-smoothstep(1.63,6.72,margin+.81*(long_wave.b-.38));
		float swash=margin*1.32+t*1.82+.73*sin(.182*xz.x+.136*xz.y+t*.5)+.84*sin(xz.x*.317)+1.69*(long_wave.a-.4);
		float ragged=1.-smoothstep(.014,.526,abs(fract(swash/TAU)-.5)*2.);
		float fluff=smoothstep(.189,.77,lattice+.14*short_wave.a);
		foam+=sea*surf*fluff*(.148+.634*ragged)*(.75+.43*cloud);
	}
	// Swash curls around actual piles, leaving the boarding gap clear.
	if (quay.w>0. && close>0. && abs(xz.x-quay.x)<4.) {
		float pile=quay.y+clamp(round((xz.y-quay.y)/3.)*3.,0.,quay.w);
		vec2 v=vec2(abs(xz.x-quay.x)-1.794,xz.y-pile);
		float r=length(v);
		if (r<1.65 && (xz.x<quay.x || abs(pile-quay.z)>=4.6)) {
			float eddy=fract(r*.94-t*.76+long_wave.b*.29+.12*v.y);
			float ring=1.-smoothstep(.026,.22,abs(eddy-.51));
			foam+=close*(1.-smoothstep(.19,1.65,r))*smoothstep(.23,.69,lattice)*(.28+.78*ring);
		}
	}
	foam=clamp(foam*(1.-smoothstep(60.,438.,d)),0.,.97);
	vec3 result=mix(body,sky,fr);
	result=mix(result,sky_tint*vec3(.52,.626,.603),foam);
	result+=spray*sky_tint*vec3(.476,.596,.633);
	direct=mix(direct*(1.-fr),vec3(.23),foam);
	if(eye.y<0.) {
		result=mix(body,vec3(.013,.089,.109)*sky_tint,.74);
		sunlight=vec3(0.);
	}
	float fog=1.-exp(-d*mist_density);
	EMISSION=mix(result,mist,fog);
	ALBEDO=direct*(1.-fog);
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
	ROUGHNESS=.98;
	SPECULAR=.0;
	ALPHA=1.;
}

void light(){
	float diffuse=max(0.,dot(NORMAL,LIGHT));
	if(LIGHT_IS_DIRECTIONAL){
		DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*(.27+.73*diffuse)/PI;
		float sun=clamp(dot(normalize(LIGHT+VIEW),NORMAL),.0,1.);
		float points=.007*pow(sun,175.)+.034*pow(sun,1414.)+.19*pow(sun,8741.);
		SPECULAR_LIGHT+=ATTENUATION*(sunlight+points*LIGHT_COLOR*(1.-cloud*.88));
	}else{
		float hot=pow(max(dot(normalize(LIGHT+VIEW),NORMAL),0.),143.);
		SPECULAR_LIGHT+=ATTENUATION*LIGHT_COLOR*hot*.69;
		DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*diffuse/PI;
	}
}
