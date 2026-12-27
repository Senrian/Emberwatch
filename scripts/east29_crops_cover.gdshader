shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/understory_passage.gdshaderinc"
uniform vec3 traveler=vec3(10000.);
uniform float reach=44.;
instance uniform float reveal=1.;
varying vec3 n;
varying vec3 pigment;
varying float part;
varying vec3 point;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	vec3 local=VERTEX-base;
	part=COLOR.a;
	point=VERTEX;
	float height=max(.0,local.y);
	float seed=INSTANCE_CUSTOM.x;
	float age=INSTANCE_CUSTOM.y;
	float damp=INSTANCE_CUSTOM.z;
	float limit=mix(.79,1.,smoothstep(63.,93.,tree_range))*reach*(.853+.147*seed)*reveal;
	float distance_to_eye=length(CAMERA_POSITION_WORLD-base);
	float fade=1.-smoothstep(.716*limit,limit,distance_to_eye);
	float herb=1.-step(.891,part);
	if(fade<.001){
		VERTEX=base;
	}else{
		// Grass bends across the ditch and recovers after boots, hooves
		// and tyres move on. Taro leaves lean slowly on heavier stems.
		float pulse=gust(VERTEX.xz,TIME);
		float oscillate=sin(dot(VERTEX,vec3(3.18,6.52,4.83))-TIME*3.84+seed*6.28);
		float bend=herb*min(.89,height*height)*(.289*pulse+.057*oscillate);
		VERTEX.xz+=vec2(bend,bend*.468);
		VERTEX.y-=bend*bend*.41;
		if(distance_to_eye<16.&&herb>.1){
			vec2 offset=VERTEX.xz-traveler.xz;
			float push=(1.-smoothstep(.0,.557,dot(offset,offset)))*(1.-smoothstep(.51,1.79,abs(base.y-traveler.y)));
			VERTEX.xz+=offset*push*height*1.21;
			VERTEX.y-=push*height*.46;
			VERTEX=settle_stem(VERTEX,base);
		}
		VERTEX.y-=height*(1.-fade);
		VERTEX.xz=mix(base.xz,VERTEX.xz,smoothstep(.0,.51,fade));
		n=normalize(NORMAL+vec3(-bend*.296,.469,-.16*bend));
		pigment=COLOR.rgb;
		float warmth=.72+.51*seed;
		if(part<.51){
			float old=smoothstep(.46,.97,age);
			pigment*=mix(vec3(.816,1.061,.847),vec3(1.189,.883,.597),old);
			float bright=1.-.57*(1.-smoothstep(.01,.251,height));
			pigment*=warmth*bright;
		}else if(part>.891){
			pigment*=.736+.41*age;
		}else{
			pigment*=.93+.24*seed;
			if(damp>.87&&part<.619){
				pigment*=mix(vec3(1.11,.47,.61),vec3(1.14,.89,.86),seed);
			}
		}
		pigment*=1.-.19*climate.y-.21*damp;
	}
}
void fragment(){
	vec3 c=pigment;
	float delta=abs(UV.x-.5);
	float detail=1.-smoothstep(.017,.24,max(fwidth(UV.x),fwidth(UV.y)));
	if(part<.49){
		float spine=1.-smoothstep(.0,.053,delta);
		float stripe=cos(UV.y*85.1-delta*21.6+.381*sin(UV.y*29.));
		float vein_map=mix(.07*cos(UV.y*12.91+UV.x*15.),.093*stripe+.167*spine,step(.31,part));
		c*=.94+detail*vein_map;
		BACKLIGHT=c*(part<.23?.49:.25);
	}else if(part<.613){
		float seed=seed_at(floor(vec2(UV.x*11.,UV.y*19.)));
		c*=.89+.24*seed*detail;
		BACKLIGHT=.37*c;
	}else if(part<.87){
		c*=.89+.216*UV.y+.083*detail*cos(19.*UV.x+UV.y);
		BACKLIGHT=.22*c;
	}else{
		c*=.91+.186*seed_at(floor(point.xz*61.))*detail;
		if(part>.975){
			// Fissures run with the fibers of fallen branches.
			float split=fract(UV.x*17.+.29*cos(UV.x*35.+UV.y*7.1)+.086*sin(UV.y*41.));
			c*=1.-.39*(1.-smoothstep(.0,.126,abs(split-.5)))*detail;
		}else if(part>.947){
			// Fine radial gills beneath each mature fruiting body.
			c*=1.+.143*cos(UV.x*213.6283)*detail;
			BACKLIGHT=c*.17;
		}
	}
	vec3 normal=normalize(mat3(VIEW_MATRIX)*normalize(n));
	NORMAL=dot(normal,VIEW)<.0?-normal:normal;
	ALBEDO=c;
	ROUGHNESS=.813-.196*climate.y;
	SPECULAR=.18+.081*climate.y;
}
