shader_type sky;
// The three panorama sources retain their photographed gradients and clouds.
// Match each bright core to the moving sun instead of drawing two separate suns.
uniform sampler2D noon : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stars : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 blend;
uniform float boreal;
uniform float season_time;
uniform vec3 solar;
uniform float overcast=.0;

uniform sampler2D jetstream : filter_linear_mipmap, repeat_enable;
uniform vec3 daylight_ray=vec3(.0,.73,.68);
uniform vec3 moon_ray=vec3(.0,.73,-.68);
uniform vec4 light_period=vec4(.0);
uniform vec4 cloud_view=vec4(.0);
uniform vec3 air_color=vec3(.19,.266,.374);
uniform vec2 wind_phase=vec2(.0);
uniform float sidereal=.0;
uniform float whiteout=.0;
uniform vec4 storm_light=vec4(.0);

float hash(float x){return fract(sin(x*783.22+46.71)*8574.139);}
float wave(float a){
	float x=fract(a);
	return mix(hash(floor(a)),hash(floor(a)+1.),x*x*(3.-2.*x));
}

vec3 northern_lights(vec3 ray){
	float a=atan(ray.x,-ray.z);
	float fade=smoothstep(.02,.24,ray.y)*(1.-smoothstep(1.5,2.9,abs(a)))*boreal;
	float t=season_time*.064;
	float theta=asin(clamp(ray.y,0.,1.));
	float sway=.24+wave(1.8*a-t*.3)*.21+.085*sin(t+a*6.)+.021*wave(a*16.+t);
	float beams=wave(43.*a+t*2.)*.47+wave(123.*a+t)*.19+wave(6.*a-t)*.34;
	float z=theta-sway-.004*wave(a*140.+t);
	float layer=smoothstep(-.019,.025,z)*exp(-max(0.,z)*7.7);
	float veil=smoothstep(-.035,.027,z+.102)*exp(-max(.0,z+.102)*15.);
	vec3 ribbon=mix(vec3(.044,1.18,.69),vec3(.35,.27,1.04),smoothstep(.012,.34,z));
	vec3 curtains=layer*ribbon*(.4+1.46*beams)+veil*vec3(.09,.66,.65)*beams;
	// A second, thinner arc climbs along a different field line.
	float fold=theta-.55-.124*sin(a*2.77-t*.23)-.044*wave(a*9.+t*.41);
	float streamer=smoothstep(-.039,.056,fold)*exp(-max(.0,fold)*14.);
	float fringe=.36+.64*wave(71.*a+t*.43);
	return fade*(curtains+vec3(.056,.341,.398)*(streamer*fringe));
}

#include "res://scripts/atmosphere_celestial.gdshaderinc"

// Project the hemisphere onto a spheroid. This matches the photographed sun to
// its actual elevation without creating discontinuities across the meridian.
vec2 angle_uv(vec3 ray,vec3 light,vec2 peak) {
	vec2 axis=normalize(light.xz);
	float q=dot(ray.xz,axis);
	float azimuth=atan(dot(ray.xz,vec2(-axis.y,axis.x)),q);
	float ratio=tan(peak.y)*length(light.xz)/max(.095,light.y);
	float vertical=clamp(ratio,.586,3.8);
	float alt=atan(ray.y*vertical,max(.00001,length(ray.xz)));
	return vec2(peak.x+azimuth/TAU,.5-alt/PI);
}

vec3 range_limit(vec3 c,float peak){
	return c/(1.+max(max(c.r,c.g),c.b)/peak);
}

vec3 dynamic_sky(vec3 ray){
	vec3 weights=light_period.xyz;
	float day=weights.x;
	float evening=weights.y;
	float dark=weights.z;
	float y=max(.0,ray.y);
	float solar_angle=clamp(dot(ray,daylight_ray),0.,1.);
	float lunar_angle=clamp(dot(ray,moon_ray),0.,1.);
	float low=1.-smoothstep(.008,.491,daylight_ray.y);
	float blue=smoothstep(.015,.81,y);
	float facing=solar_angle*solar_angle;
	vec3 c=vec3(.0);
	if(day>.0002){
		vec2 uv=angle_uv(ray,daylight_ray,vec2(.594971,.83602));
		vec3 clouds=range_limit(textureLod(noon,uv,.0).rgb,4.32);
		vec3 air=mix(vec3(.36,.47,.621),vec3(.076,.175,.352),blue);
		clouds=mix(clouds,air,.21+.076*(1.-blue));
		c+=day*clouds*mix(vec3(.984,1.036,1.107),vec3(1.31,.961,.77),low*facing);
	}
	if(evening>.0002){
		vec2 uv=angle_uv(ray,daylight_ray,vec2(.606201,.18868));
		vec3 twilight=range_limit(textureLod(dusk,uv,.0).rgb,5.22);
		float ripeness=low*(.34+.66*facing);
		vec3 tint=mix(vec3(.638,.732,.876),vec3(1.448,.748,.446),ripeness);
		tint=mix(tint,vec3(.46,.623,.891),blue*.85);
		c+=evening*twilight*tint*(.896-.306*blue);
	}
	if(dark>.0002){
		vec2 uv=angle_uv(ray,moon_ray,vec2(.601318,1.06002));
		vec2 core=uv-vec2(.601318,.162581);
		float ring=length(core*vec2(3.074,3.142));
		vec3 lunar=range_limit(textureLod(stars,uv,.0).rgb,2.38);
		if(ring<.069){
			// The source is a compressed HDR panorama. Replace its small baked
			// disc by the adjacent haze before projecting the dynamic surface.
			vec2 center=vec2(.601318,.162581);
			vec2 radius=vec2(.013,.0);
			vec3 neighbors=textureLod(stars,center+radius,.0).rgb;
			neighbors+=textureLod(stars,center-radius,.0).rgb;
			neighbors+=textureLod(stars,center+radius.yx,.0).rgb;
			neighbors+=textureLod(stars,center-radius.yx,.0).rgb;
			vec3 halo=range_limit(neighbors*.25,2.38);
			halo*=1.+.207*(1.-smoothstep(.0,.061,ring));
			lunar=mix(halo,lunar,smoothstep(.028,.069,ring));
		}
		// The photographed sky has a broad lunar halo. Reduce only its core
		// under a crescent so that low-light cloud texture survives the cycle.
		float fraction=lunar_cycle.z*smoothstep(-.032,.132,moon_ray.y);
		float boost=mix(.53,.784,fraction);
		lunar*=1.-pow(lunar_angle,69.)*(.828-.33*fraction);
		lunar*=mix(1.-.86*(1.-smoothstep(.021,.474,ring)),1.,fraction);
		c+=dark*lunar*vec3(.579,.842,1.214)*boost;
	}
	// The projected heights are fixed in metres. Flight changes the parallax
	// while a low sun lights thin cloud edges as the wind moves them overhead.
	vec2 footprint=cloud_view.xy+ray.xz*(cloud_view.z/(y+.042));
	float mip=clamp(1.1-log2(y+.14),.0,4.);
	vec2 cover=textureLod(jetstream,footprint,mip-.91).rg;
	float whorl=textureLod(jetstream,footprint*2.72+wind_phase,.0).g;
	float opacity=clamp(cover.r*.73+cover.g*.18+whorl*.21-.127,.0,1.);
	float wisps=smoothstep(.13,.61,opacity)*(1.-smoothstep(.73,1.,opacity));
	float clouds=smoothstep(.024,.222,y);
	vec3 haze=mix(vec3(.367,.519,.793),vec3(1.384,.735,.347),low*facing);
	haze*=day*.938+evening*.714+dark*.149;
	c=mix(c,haze,clouds*(.067*wisps+.046*opacity));
	float attenuation=1.-opacity*clouds*.462;
	float air_mass=smoothstep(-.068,.061,daylight_ray.y);
	vec3 warmth=mix(vec3(1.,.854,.663),vec3(1.,.42,.122),low);
	// Approximate forward scattering from broad aureole to 0.6 degree core.
	float solar_scatter=pow(solar_angle,19.)*.186+pow(solar_angle,185.)*.334+pow(solar_angle,2500.)*1.17;
	float solar_disc=smoothstep(.999951,.999987,solar_angle)*12.16;
	c+=warmth*air_mass*attenuation*(solar_disc+solar_scatter*(1.+low*1.37));
	if(dark>.004){
		float transmission=smoothstep(-.01,.08,moon_ray.y)*(1.-.496*opacity*clouds);
		if(transmission>0.)c+=dark*lunar_face(ray,lunar_angle,transmission);
		if(ray.y>0. && !AT_CUBEMAP_PASS && overcast<.966){
			vec3 stellar=starlight(ray,lunar_angle,opacity*clouds);
			stellar+=meteor_trail(ray)*attenuation;
			c+=dark*stellar*(1.-smoothstep(.36,.966,overcast));
		}
	}
	if(boreal>.01 && ray.y>0.)c+=northern_lights(ray);
	float rain_level=max(overcast,whiteout);
	if(rain_level>.001){
		// Rounded storm ceiling, broad updrafts below a moving high cloud bank.
		vec2 uv=cloud_view.xy*.704+ray.xz*.258/(y*.672+.484);
		vec2 base=textureLod(jetstream,uv*.732,.53).rg;
		vec2 roll=textureLod(jetstream,uv*1.784+base*.019+wind_phase,.46).rg;
		float depth=.43*base.r+.287*base.g+.21*roll.r+.083*roll.g+.041*whorl;
		float shape=smoothstep(.056,.942,depth);
		vec3 rain=vec3(.349,.429,.543)*(day+evening*.671+dark*.158);
		rain*=mix(.71,1.403,1.-y)*mix(1.436,.474,shape);
		rain+=vec3(.49,.532,.593)*pow(solar_angle,6.)*air_mass*(1.-shape)*.284;
		rain=mix(rain,rain*vec3(1.16,.933,.843),evening);
		c=mix(c,rain,rain_level*(.934+.066*opacity));
		c=mix(c,air_color,whiteout*.764);
	}
	float shore=smoothstep(-.024,.109,y);
	float weather=max(overcast,whiteout);
	float horizon=1.-smoothstep(.013,.498+.15*weather,y);
	float dust=air_mass*(.064+.21*low+.29*facing);
	vec3 rim=air_color*(1.051+dust+shore*(.226+.081*low+.077*facing*air_mass));
	rim=mix(rim,air_color,weather*.842);
	float corona=smoothstep(.898,.99999,solar_angle)*air_mass*(1.-weather*.982);
	c=mix(c,rim,horizon*(.952-.391*blue)*(1.-corona));
	if(storm_light.w>.0007 && rain_level>.25){
		float facing_cloud=max(.0,dot(ray,storm_light.xyz));
		float channel=pow(facing_cloud,32.)*.64+pow(facing_cloud,8.)*.168;
		float diffuse_glow=channel*(.57+.34*whorl+.27*cover.g);
		diffuse_glow*=storm_light.w*smoothstep(-.057,.147,y)*rain_level;
		c+=vec3(.596,.747,1.)*diffuse_glow*(.866+.376*dark);
	}
	return c;
}

void sky(){
	vec3 ray=normalize(EYEDIR);
	vec3 c=vec3(.0);
	if(light_period.w>.5){
		c=dynamic_sky(ray);
	} else {
		// Independent scene previews and the first frame of an old save.
		if(blend.x>.0002)c+=blend.x*texture(noon,SKY_COORDS).rgb;
		if(blend.y>.0002)c+=blend.y*texture(dusk,SKY_COORDS).rgb*vec3(1.13,.931,.83);
		if(blend.z>.0002)c+=blend.z*texture(stars,SKY_COORDS).rgb*vec3(.73,.91,1.28);
		float angle=max(.0,dot(ray,solar));
		c+=vec3(1.,.64,.37)*pow(angle,170.)*(blend.x*.64+blend.y*2.3);
		c+=vec3(2.,1.48,.86)*smoothstep(.99976,.99993,angle)*(1.-blend.z);
		if(boreal>.01 && ray.y>0.)c+=northern_lights(ray);
		c=mix(c,vec3(.512,.586,.694)*(blend.x+.61*blend.y+.13*blend.z),overcast*.88);
	}
	COLOR=c;
}
