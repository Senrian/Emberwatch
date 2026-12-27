shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/understory_passage.gdshaderinc"

uniform vec3 traveler = vec3(10000.);
uniform bool rose_hips=false;
uniform bool corn_poppy=false;
uniform float reach = 226.;
uniform float bend = .22;
uniform float subsurface = .34;
varying vec3 pigment;
varying vec3 stalk_normal;
varying float part;
varying float depth;
varying float fade;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 rest = VERTEX;
	float h = max(.0,rest.y-root.y);
	depth = distance(CAMERA_POSITION_WORLD,root);
	float budget = smoothstep(62.,93.,tree_range);
	float span = reach*mix(.79,1.,budget);
	fade = 1.-smoothstep(span*.72,span,depth);
	if(fade<.01) {
		VERTEX=root;
	} else {
		float seed = INSTANCE_CUSTOM.b;
		float phase = dot(rest.xz, vec2(.133,.057)) - TIME*1.77;
		float spray = .61 + .39*sin(.47*phase-.5*seed+.37*sin(phase));
		float field_gust = gust(root.xz,TIME) * (.58+.4*spray);
		float fine = sin(dot(rest.xz,vec2(11.3,13.7))-TIME*4.7+seed*6.28);
		float motion = bend*min(h*h,1.9)*(.23+field_gust+.064*fine);
		VERTEX.xz += vec2(motion,.36*motion+.026*fine*h);
		VERTEX.y -= motion*motion*.48;
		if(depth<15.){
			vec2 delta=VERTEX.xz-traveler.xz;
			float press=(1.-smoothstep(.047,.49,dot(delta,delta)))*(1.-smoothstep(1.,2.,abs(traveler.y-root.y)));
			VERTEX.xz+=delta*press*h*1.06;
			VERTEX.y-=press*h*.54;
			VERTEX=settle_stem(VERTEX,root);
		}
		// Darken the lower internodes. Sunlit seed heads appear in waves.
		float edge=smoothstep(.06,.84,h);
		float age=mix(.78,1.23,INSTANCE_CUSTOM.r);
		float shade=(.74+.31*edge)*age*(1.-.24*climate.y);
		float colour=INSTANCE_CUSTOM.g-.5;
		part=COLOR.a;
		pigment=COLOR.rgb*shade*vec3(1.+.38*colour,1.+.08*colour,1.-.26*colour);
		if(corn_poppy && part>.58 && part<.75) {
			float golden=smoothstep(.46,.89,INSTANCE_CUSTOM.g);
			float warmth=mix(.1,.674,golden);
			pigment=vec3(pigment.r*1.24,pigment.g*.44+pigment.r*warmth,pigment.b+.014);
		}
		pigment*=1.+(.19*spray+.03*fine-.07)*smoothstep(.16,.65,part);
		stalk_normal=normalize(NORMAL+vec3(-motion*.57,.87,-motion*.21));
	}
}

void fragment() {
	if (fade<1. && threshold(FRAGCOORD.xy)>fade) { discard; }
	float axis=abs(UV.x-.5);
	float filter_lod=1.-smoothstep(.025,.49,max(fwidth(UV.x),fwidth(UV.y)));
	float vein=(1.-smoothstep(.008,.063,axis))*.26;
	float fibre=cos(42.*axis+sin(UV.y*11.)*.49)*.068;
	float floret=cos(UV.y*49.-axis*3.2)*.084;
	float silk=smoothstep(.69,.99,part);
	float papery=smoothstep(.27,.63,part);
	float streak=mix(vein+fibre,floret+vein*.4,papery);
	vec3 c=pigment*(1.+(streak-.036)*filter_lod);
	vec3 n=normalize(stalk_normal);
	NORMAL=mat3(VIEW_MATRIX)*n;
	ALBEDO=c;
	ROUGHNESS=(rose_hips && part>.96) ? .347 : .82-.22*climate.y-.087*silk;
	SPECULAR=.22+.11*silk;
	BACKLIGHT=c*(subsurface+papery*.13+silk*.11);
	RIM=.042+silk*.14;
	RIM_TINT=.71;
}
