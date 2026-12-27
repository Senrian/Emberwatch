shader_type spatial;
render_mode cull_disabled,specular_disabled,diffuse_lambert;

uniform sampler2D elevation:filter_linear,repeat_disable;
uniform sampler2D flood:filter_linear,repeat_disable;
uniform sampler2D woodshade:hint_default_white,filter_linear,repeat_disable;
uniform sampler2D ripple:filter_linear_mipmap,repeat_enable;
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D noon:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D dusk:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stars:source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 phases=vec3(1.,.0,.0);
uniform vec3 solar=vec3(.43,.74,-.46);
uniform vec3 sky_tint=vec3(1.);
uniform float sky_power=.78;
uniform float cloud=.0;
uniform float rain=.0;
uniform bool skies=false;
uniform bool simple=false;
uniform vec2 DOMAIN=vec2(10244.,3076.);
uniform vec2 ORIGIN=vec2(4094.,-4098.);
varying vec3 p;
varying vec2 current;
float lake(vec2 uv){return textureLod(flood,uv,.0).r;}
void vertex(){
	vec2 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	vec2 uv=(pos-ORIGIN)/DOMAIN;
	float y=lake(uv);
	VERTEX.y=y;
	p=vec3(pos.x,y,pos.y);
	vec2 dx=vec2(4.,.0)/DOMAIN;
	vec2 dz=vec2(.0,4.)/DOMAIN;
	current=vec2(lake(uv-dx)-lake(uv+dx),lake(uv-dz)-lake(uv+dz))*.125;
	if(length(current)>1.79)current=vec2(.0);
	NORMAL=normalize(vec3(current.x,1.,current.y));
}
vec3 sky_radiance(vec3 r,float blur){
	vec2 uv=vec2(atan(r.x,-r.z)/TAU,acos(clamp(r.y,.0,1.))/PI);
	vec3 sky=mix(vec3(.461,.587,.646),vec3(.089,.231,.437),smoothstep(.031,.637,r.y));
	if(skies){
		sky=vec3(.0);
		if(phases.x>.001)sky+=phases.x*textureLod(noon,uv,blur).rgb;
		if(phases.y>.001)sky+=phases.y*textureLod(dusk,uv,blur).rgb*vec3(1.117,.876,.718);
		if(phases.z>.001)sky+=phases.z*textureLod(stars,uv,blur).rgb*vec3(.63,.81,1.22);
	}
	vec3 haze=vec3(.461,.57,.647)*(1.-.78*phases.z-.31*phases.y);
	return mix(min(sky,vec3(3.)),haze,.84*cloud)*sky_power;
}
void fragment(){
	if(p.y< -7.96)discard;
	vec2 uv=(p.xz-ORIGIN)/DOMAIN;
	float h=textureLod(elevation,uv,.0).r;
	float depth=p.y-h;
	if(depth<-.043)discard;
	vec3 eye=CAMERA_POSITION_WORLD-p;
	float away=max(.01,length(eye));
	eye/=away;
	float run=clamp(length(current)*5.68,.0,1.);
	vec2 drift=current*min(8.,.71/max(.001,length(current)));
	float tick=TIME;
	// Broad facets stay visible from the opposite shore. The smaller
	// wavelets follow the current and carry a changing sky reflection.
	float spread=1.-smoothstep(3.,121.,away);
	vec2 swell=texture(ripple,p.xz*.00493+tick*(vec2(13.,10.)/3600.)).rg-.5;
	vec2 glint=texture(ripple,p.xz*.0219+tick*(vec2(94.,34.)/3600.)).gr-.5;
	vec2 wave=texture(ripple,p.zx*.0817+tick*(vec2(-135.,223.)/3600.)).gr-.5;
	vec2 crest=p.xz*.247+tick*(vec2(274.,-330.)/3600.);
	vec2 rising;
	if(!simple&&spread>.001&&run>.001){
		// Short, offset flow cycles keep fast rivers from stretching a
		// single normal map as time goes on. Each reset is fully hidden.
		float pulse=fract(tick*.25);
		float second=fract(pulse+.5);
		vec2 a=texture(ripple,crest-drift*(pulse-.5)*.988).rg;
		vec2 b=texture(ripple,crest-drift*(second-.5)*.988).rg;
		rising=mix(a,b,abs(pulse*2.-1.))-.5;
	}else{
		rising=texture(ripple,crest).rg-.5;
	}
	vec2 tilt=(swell*.224+glint*.188+wave*.206+rising*.257*spread)*(.919+.963*run+.647*rain);
	tilt+=vec2(sin(dot(p.xz,vec2(1.89,.671))+tick*1.81),
		cos(dot(p.xz,vec2(.73,-3.79))+tick*3.117))*.0061*spread;
	vec3 normal=normalize(vec3(current.x+tilt.x,1.,current.y+tilt.y));
	vec3 r=reflect(-eye,normal);
	r.y=max(.015,r.y);
	float f=pow(1.-clamp(dot(eye,normal),.0,1.),4.);
	vec3 reflected=sky_radiance(r,1.4+2.4*run+rain);
	if(r.y<.792&&away<1567.){
		// Cast into the same hills seen on the far side of the water.
		// The forest density adds the volume of the trees above the shore.
		float reach=9.;
		vec3 hit=vec3(.0);
		float above=.0;
		for(int i=0;i<10;i++){
			if(simple&&i>=6)break;
			vec3 at=p+r*reach;
			vec2 q=(at.xz-ORIGIN)/DOMAIN;
			if(min(q.x,q.y)<.0||max(q.x,q.y)>1.)break;
			float top=textureLod(elevation,q,.0).r;
			float tree=1.-textureLod(woodshade,q,.0).r;
			float gap=top+tree*10.7-at.y;
			if(gap>.0){
				float crown=smoothstep(.13,.79,tree);
				hit=mix(vec3(.116,.161,.077),vec3(.037,.071,.041),crown);
				hit=mix(hit,vec3(.219,.231,.234),smoothstep(368.,547.,top));
				hit=mix(hit,vec3(.593,.659,.714),smoothstep(692.,857.,top));
				hit=mix(hit,vec3(.267,.321,.378),smoothstep(98.,1701.,reach));
				above=smoothstep(.0,1.3,gap);
				break;
			}
			reach*=simple?2.61:1.839;
		}
		reflected=mix(reflected,hit*sky_power,above*(1.-smoothstep(889.,1561.,away)));
	}
	float clear=smoothstep(.0,4.26,depth);
	float south=1.-step(.0,ORIGIN.x);
	vec3 pebble=texture(gravel,p.xz*.283+tilt*.649*clamp(depth,.0,1.)).rgb;
	vec3 bed=pebble*mix(vec3(.427,.674,.593),vec3(.659,.687,.424),south);
	// The pebbles remain fixed at the edge. Light concentrates under
	// wavelet crests and dies away below the first metre of water.
	float sunlight=(1.-cloud)*max(.0,solar.y)*spread;
	float lattice=1.-smoothstep(.006,.053,abs(wave.x+.711*glint.y+rising.x*.769));
	bed*=.938+sunlight*(.638*lattice-.076);
	vec3 shallows=mix(vec3(.013,.128,.134),vec3(.057,.131,.082),south);
	vec3 body=mix(shallows,vec3(.004,.043,.068),smoothstep(1.06,9.,depth));
	body=mix(bed,body,smoothstep(.0,1.89-.46*south,depth));
	float foam=smoothstep(.113,.281,abs(wave.x+glint.y*.73+.47*rising.x*spread))*run;
	float lace=clamp(.47+1.49*wave.x+.972*rising.y-.71*glint.y,.0,1.);
	foam+=.367*(1.-smoothstep(.0,.314,depth+.056*(lace-.5)))*lace*lace;
	foam=clamp(foam,.0,1.);
	body=mix(body,vec3(.73,.817,.834),foam*.68);
	float mirror=(.133+.743*f)*(.64+.36*clear)*(1.-.34*foam);
	ALBEDO=body*(1.-mirror);
	ROUGHNESS=.174+.271*run+.26*rain+.169*foam;
	float sun=pow(clamp(dot(solar,r),.0,1.),891.-471.*run);
	EMISSION=reflected*mirror*sky_tint+vec3(1.,.892,.672)*sun*(1.-cloud)*max(.0,solar.y)*4.;
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
}

void light(){
	if(LIGHT_IS_DIRECTIONAL){
		float sun=max(.0,dot(normalize(LIGHT+VIEW),NORMAL));
		float fleck=.029*pow(sun,229.)+.071*pow(sun,1514.)+.267*pow(sun,7248.);
		SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*fleck;
	}
	DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(.16+.84*max(.0,dot(NORMAL,LIGHT)))/PI;
}
