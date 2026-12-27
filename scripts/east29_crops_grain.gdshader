shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/understory_passage.gdshaderinc"

uniform vec3 traveler=vec3(10000.);
uniform bool young=false;
uniform bool micro=false;
varying float family;
varying float fade;
varying float bulk;
varying flat float reaped;
varying vec3 n;
varying vec3 ink;
varying vec3 p;
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	p=VERTEX;
	n=NORMAL;
	family=COLOR.a;
	ink=COLOR.rgb;
	float height=max(.0,VERTEX.y-foot.y);
	float distance_to_eye=length(CAMERA_POSITION_WORLD-foot);
	float limit=mix(11.7,15.1,smoothstep(62.,93.,tree_range));
	fade=micro?1.-smoothstep(limit*.61,limit,distance_to_eye):1.;
	float seed=INSTANCE_CUSTOM.x;
	reaped=step(1.5,seed);
	seed-=2.*reaped;
	float age=INSTANCE_CUSTOM.y;
	float damp=INSTANCE_CUSTOM.z;
	float green=fract(INSTANCE_CUSTOM.w);
	int border=int(floor(INSTANCE_CUSTOM.w));
	float phase=dot(p.xz,vec2(.192,.068))-.873*TIME;
	float wave=sin(phase+cos(phase*.49)+.34*sin(.61*phase-1.29*TIME));
	float ridges=sin(.47*p.x+.31*p.z+wave*.49);
	float wind=gust(p.xz,TIME);
	float fine=.049*sin(dot(p.xz,vec2(5.61,7.38))-TIME*4.3);
	float sway=(.26*wind+.119*wave+fine);
	float motion=height*height*sway;
	bool broad=family>.94;
	bulk=1.;
	if(!broad){
		VERTEX.xz+=vec2(motion,.374*motion);
		VERTEX.y-=motion*motion*.526;
	}else{
		float under=smoothstep(9.,30.,distance_to_eye);
		float low=(1.-under)*(.46+.06*ridges);
		bulk=under;
		float rim=1.;
		if((border&1)!=0)rim=min(rim,UV.x);
		if((border&2)!=0)rim=min(rim,1.-UV.x);
		if((border&4)!=0)rim=min(rim,UV.y);
		if((border&8)!=0)rim=min(rim,1.-UV.y);
		bulk*=smoothstep(.0,.28,rim);
		VERTEX.y+=height*(.063*wave+.036*ridges-low-.27*(1.-bulk));
	}
	if(distance_to_eye<19.){
		vec2 delta=VERTEX.xz-traveler.xz;
		float hit=(1.-smoothstep(.026,.421,dot(delta,delta)))*(1.-smoothstep(1.,2.21,abs(foot.y-traveler.y)));
		VERTEX.xz+=delta*hit*height*1.19;
		VERTEX.y-=hit*height*.69;
		VERTEX=settle_stem(VERTEX,foot);
	}
	float sun=.919+.123*wave+.083*ridges+.037*fine;
	float tone=young?.76+.41*green:.99+.18*age;
	float shade=1.-.29*climate.y;
	vec3 dye=mix(vec3(1.,1.,1.),vec3(.593,.87,.66),damp*.39+green*.171);
	if(!young && family<.22)ink=mix(ink,vec3(.573,.371,.047),.36);
	ink*=dye*sun*tone*shade;
	n=normalize(n+vec3(-motion*.43,.711,-motion*.179));
	if(reaped>.5 && !broad && dot(UV2,UV2)<.64){
		// Keep the root collar in the mud. Cut whole hills together,
		// so the detached kernels share the exact stalk boundary.
		if(micro||family>.226)VERTEX=foot;
		else VERTEX.y=foot.y+.153*height;
	}
	if(micro && fade<.02)VERTEX=foot;
}
void fragment(){
	if(micro && fade<.999 && threshold(FRAGCOORD.xy)>fade)discard;
	vec3 c=ink;
	float near=1.-smoothstep(.026,.26,max(fwidth(UV.x),fwidth(UV.y)));
	float tip=UV.y;
	if(family>.94){
		if(bulk<.999 && threshold(FRAGCOORD.xy)>bulk)discard;
		if(reaped>.5 && length(UV-.5)<.354)discard;
		// At aircraft height resolve the distant heads as broken bands.
		vec2 row=UV*vec2(6.,6.);
		vec2 cell=fract(row)-.5;
		float wind=sin(p.x*.436+p.z*.34-TIME*2.21);
		float crown=pow(1.-clamp(length(cell),.0,1.),3.);
		float groove=smoothstep(.28,.49,abs(cell.x+.043*wind));
		float hue=.78+.09*sin(p.x*.93+p.z*1.37)+.053*sin(p.x*3.49-p.z*2.231);
		if(young && groove>.46)discard;
		c*=hue+.319*crown-.146*groove+.081*wind;
	}else if(family>.43){
		float husk=.5+.5*cos(83.*tip+8.94*UV.x);
		c*=.839+near*(.253*husk+.14*tip);
	}else{
		float mid=1.-smoothstep(.0,.074,abs(UV.x-.5));
		c*=.84+near*(.176*mid+.065*cos(21.*UV.x+1.16*tip));
	}
	vec3 normal=normalize(mat3(VIEW_MATRIX)*n);
	NORMAL=dot(normal,VIEW)<.0?-normal:normal;
	ALBEDO=c;
	BACKLIGHT=c*(family<.3?.419:.227);
	ROUGHNESS=.813-.173*climate.y;
	SPECULAR=.187;
}