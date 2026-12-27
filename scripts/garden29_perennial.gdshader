shader_type spatial;
render_mode cull_disabled,world_vertex_coords;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/understory_passage.gdshaderinc"
uniform vec3 traveler=vec3(10000.);
uniform int kind=0;
varying vec3 p;
varying vec3 n;
varying vec3 ink;
varying float fade;
varying float family;
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	p=VERTEX;
	float h=max(.0,VERTEX.y-foot.y);
	float d=distance(CAMERA_POSITION_WORLD,foot);
	float bound=tree_range*(kind==0?1.57:1.36);
	fade=1.-smoothstep(bound*.78,bound,d);
	family=COLOR.a;
	ink=COLOR.rgb;
	n=NORMAL;
	if(fade<.01){
		VERTEX=foot;
	}else{
		float phase=INSTANCE_CUSTOM.b*6.28;
		float wind=gust(foot.xz,TIME);
		float movement=min(1.43,h*h)*(.078+.038*float(kind==2))*wind;
		float ripple=sin(dot(p,vec3(4.73,7.23,4.16))-TIME*5.11+phase)*.008;
		float bend=movement+h*ripple;
		VERTEX.xz+=vec2(bend,bend*.364);
		VERTEX.y-=bend*bend*.31;
		if(d<14.){
			vec2 toward=VERTEX.xz-traveler.xz;
			float push=(1.-smoothstep(.036,.47,dot(toward,toward)))*(1.-smoothstep(1.,1.93,abs(foot.y-traveler.y)));
			VERTEX.xz+=toward*push*h*.87;
			VERTEX.y-=push*h*.26;
			VERTEX=mix(VERTEX,settle_stem(VERTEX,foot),kind==2?.66:.26);
		}
		float age=INSTANCE_CUSTOM.r;
		float ph=INSTANCE_CUSTOM.g;
		float growth=.56+.46*smoothstep(.18,kind==2?1.59:.86,h);
		if(family>.41 && family<.51){
			vec3 blue=vec3(.179,.276,.674);
			vec3 purple=vec3(.513,.211,.57);
			vec3 pink=vec3(.733,.281,.357);
			vec3 hydrangea=mix(mix(blue,purple,smoothstep(.09,.61,ph)),pink,smoothstep(.54,.92,ph));
			ink=mix(ink,hydrangea,.63)*(.78+.49*COLOR.r);
			if(UV.x==.5 && UV.y<.64)ink=vec3(.706,.579,.237);
		}else if(family<.31){
			ink*=mix(vec3(.66,.791,.79),vec3(1.32,1.293,.84),age);
		}
		float warm=.93+.19*age;
		ink*=growth*warm*(1.-.24*climate.y);
		n=normalize(n+vec3(-movement*.47,.474,.0));
	}
}
void fragment(){
	if(fade<1. && threshold(FRAGCOORD.xy)>fade)discard;
	vec3 c=ink;
	float ridge=abs(UV.x-.5);
	float t=UV.y;
	float filter_lod=1.-smoothstep(.04,.21,fwidth(t));
	if(family>.16 && family<.34){
		float spine=1.-smoothstep(.0,.038,ridge);
		float v=13.2*t-4.12*ridge+.94*sin(t*4.57);
		float vein=1.-smoothstep(.0,.133,abs(fract(v)-.5));
		float pores=seed_at(floor(p.xz*38.));
		c*=.91+(.21*spine+.145*vein-.123*ridge+.17*pores)*filter_lod;
	}else if(family>.75){
		c*=1.-.34*pow(1.-t,3.)+.086*sin(UV.x*36.+t*1.84)*filter_lod;
	}else if(family>.43 && family<.57){
		c*=.869+.273*t+.136*cos(14.*ridge-.137*t)*filter_lod;
	}else if(family>.57 && family<.72){
		float sunflower=cos(t*76.1+UV.x*15.71)*cos(UV.x*198.);
		c*=.91+.148*sunflower;
	}
	vec3 normal=mat3(VIEW_MATRIX)*normalize(n);
	NORMAL=dot(normal,VIEW)<.0?-normal:normal;
	ALBEDO=c;
	ROUGHNESS=.796-.226*climate.y;
	SPECULAR=.27;
	BACKLIGHT=c*(family>.16?.34:.09);
}