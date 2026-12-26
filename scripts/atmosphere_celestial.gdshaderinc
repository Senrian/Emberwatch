// Galactic coordinates are fixed to the sidereal frame. The two-channel field
// stores diffuse stellar density and dust chemistry, independent of exposure.
uniform sampler2D milky_way : filter_linear_mipmap, repeat_enable;
uniform sampler2D lunar_ground : filter_linear_mipmap, repeat_disable;
uniform vec3 lunar_cycle=vec3(1.,0.,1.);
uniform vec4 meteor_origin=vec4(0.);
uniform vec4 meteor_vector=vec4(0.);
uniform vec4 meteor_energy=vec4(0.);
uniform float angular_pitch=.00143;
uniform bool simple_stars=false;

float stellar_noise(vec3 p) {
	p=fract(p*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yxz+19.19);
	return fract((p.x+p.y)*p.z);
}
vec3 polar_frame(vec3 ray) {
	vec3 pole=vec3(.0,.729,-.684);
	float sn=sin(sidereal);
	float cs=cos(sidereal);
	return ray*cs+cross(pole,ray)*sn+pole*dot(pole,ray)*(1.-cs);
}
vec3 star_shell(vec3 q,float grid,float cutoff,float amplitude,float haze) {
	vec3 uv=q*grid+vec3(.236,.781,.143);
	vec3 cell=floor(uv);
	float h=stellar_noise(cell);
	if(h<cutoff)return vec3(.0);
	float emission=(h-cutoff)/(1.-cutoff);
	// Tiny bright sources filter to one sample in the eyepiece. The falloff
	// perpendicular to the sightline controls size, not the projected radius.
	vec3 v=fract(uv)-.5;
	float plane=dot(v,q);
	float r2=max(.0,dot(v,v)-plane*plane);
	float vertical=1.-smoothstep(.104,.384,abs(plane));
	float spectral=fract(h*487.77);
	float aperture=clamp(grid*angular_pitch,.027,.457);
	float spread=mix(.206,.519,smoothstep(.427,1.,emission))*aperture;
	float radius=clamp(.018+spread,.036,.187);
	float energy=exp(-r2/(radius*radius))*vertical;
	if(emission>.865){
		float bloom=exp(-r2/(.005+radius*radius*3.14));
		energy+=bloom*.089*smoothstep(.865,1.,emission)*vertical;
	}
	float wave=sin(season_time*(.42+spectral)+h*1122.);
	float twinkle=1.+(.055+haze*.206)*wave;
	vec3 tint=mix(vec3(.612,.779,1.2),vec3(1.22,1.,.68),spectral);
	return tint*energy*(.067+emission*emission*emission)*amplitude*twinkle;
}

vec3 starlight(vec3 ray,float moon_angle,float cover) {
	vec3 q=polar_frame(ray);
	vec3 center=normalize(vec3(-.412,.326,.850));
	vec3 pole=normalize(cross(center,vec3(.62,.82,-.17)));
	vec3 arm=cross(pole,center);
	float ordinate=dot(pole,q);
	float opacity=1.-.856*cover*cover;
	float cutoff=smoothstep(.015,.356,ray.y);
	float glow=lunar_cycle.z*smoothstep(.002,.314,moon_ray.y);
	float moonwash=glow*(.173+.744*pow(moon_angle,11.));
	vec3 glow_map=vec3(0.);
	float disc=0.;
	if(abs(ordinate)<.711){
		float lon=atan(dot(q,arm),dot(q,center));
		float lat=asin(ordinate);
		vec2 uv=vec2(lon/TAU+.5,lat*.63661977+.5);
		vec2 layer=textureLod(milky_way,uv,.0).rg;
		float weight=1.-smoothstep(.352,.708,abs(ordinate));
		disc=layer.r*weight;
		float heart=exp(-lon*lon*2.8);
		vec3 shade=mix(vec3(.328,.516,.846),vec3(1.061,.741,.484),clamp(.629*heart+.622*layer.g-.162,.0,1.));
		float amplitude=disc*(.065+disc*.371);
		glow_map=shade*amplitude*(.641+.812*layer.g);
	}
	float haze=1.-smoothstep(.136,.58,ray.y);
	vec3 light=star_shell(q,158.,.943,2.981,haze);
	if(!simple_stars){
		light+=star_shell(q.yzx,379.,.969-disc*.128,.814,haze);
		if(angular_pitch<.000792)light+=star_shell(q.zxy,953.,.991-disc*.064,.419,haze);
	}
	return (glow_map+light)*opacity*cutoff*(1.-moonwash);
}

vec3 lunar_face(vec3 ray,float cosine,float through) {
	vec3 color=vec3(0.);
	float lit=lunar_cycle.z;
	if(cosine>.999945){
		vec3 east=normalize(cross(vec3(.0,1.,.0),moon_ray));
		vec3 north=cross(moon_ray,east);
		vec2 p=vec2(dot(ray,east),-dot(ray,north))/.00671;
		float r=length(p);
		float radial=sqrt(max(.0,1.-r*r));
		float width=clamp(angular_pitch/.00671,.009,.193);
		float opacity=1.-smoothstep(1.-width*.693,1.+width*.34,r);
		float cosine_incident=radial*lunar_cycle.x-p.x*lunar_cycle.y;
		float illuminated=smoothstep(-.053,.107,cosine_incident);
		float lod=clamp(log2(max(.0001,width)*128.),.0,5.);
		float rock=textureLod(lunar_ground,p*.5+.5,lod).r;
		float grain=mix(.674,1.091,radial)*mix(.692,1.,max(.0,cosine_incident));
		rock=clamp((rock-.571)*1.217+.526,.117,.993);
		vec3 soil=mix(vec3(.854,.913,1.07),vec3(1.093,.812,.543),1.-smoothstep(.006,.191,moon_ray.y));
		color=soil*opacity*rock*(.067+grain*illuminated*4.62);
	}
	float scatter=pow(cosine,151.)*.249+pow(cosine,2257.)*.199;
	return (color+lit*vec3(.821,.927,1.)*scatter)*through;
}

vec3 meteor_trail(vec3 ray){
	if(meteor_energy.x<=.0)return vec3(.0);
	vec3 up=meteor_origin.xyz;
	vec3 along=meteor_vector.xyz;
	float forward=dot(ray,up);
	if(forward<.713)return vec3(.0);
	float cross_track=dot(ray,cross(up,along));
	if(abs(cross_track)>.019)return vec3(.0);
	float arc=atan(dot(ray,along),forward);
	float t=meteor_origin.w;
	float length_m=meteor_vector.w;
	float ahead=arc-t;
	float tail=1.-smoothstep(.0,length_m,-ahead);
	float width=max(.00036,angular_pitch*.572);
	float strip=exp(-cross_track*cross_track/(width*width));
	float tip=1.-smoothstep(.0,width*1.18,ahead);
	float foot=smoothstep(-.003,.018,arc);
	float core=exp(-(cross_track*cross_track+ahead*ahead)/(width*width*2.23));
	float smoke=exp(-cross_track*cross_track/(width*width*17.6));
	float trail=(strip+.043*smoke)*tail*tip*foot;
	vec3 ion=mix(vec3(.746,.874,1.08),vec3(.567,1.026,.832),meteor_energy.y);
	vec3 tint=mix(vec3(.844,.526,.364),ion,tail);
	return (tint*trail*1.882+ion*core*3.471)*meteor_energy.x;
}
