shader_type spatial;
render_mode cull_disabled,world_vertex_coords,diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D earth:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D lawn:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D furrow:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D granite:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fissure:hint_normal,repeat_enable,filter_linear_mipmap;
uniform bool rocks=false;
instance uniform float bank_range=.0;
varying vec3 base_normal;
varying vec3 pos;
varying float above;
varying vec3 hue;
varying flat float dissolve;
varying flat float brine;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 delta=VERTEX-root;
	dissolve=.0;
	if(bank_range>.0){
		float reach=bank_range*mix(.767,1.,smoothstep(63.,93.,tree_range))*(.913+.087*INSTANCE_CUSTOM.x);
		dissolve=smoothstep(.789*reach,reach,distance(root,CAMERA_POSITION_WORLD));
	}
	if(dissolve>.999){
		VERTEX=root;
	}else if(!rocks){
		vec3 away=MODEL_MATRIX[2].xyz;
		float along=dot(delta,away);
		vec2 rim=VERTEX.xz-away.xz*along;
		float growth=.54*sin(dot(rim,vec2(.57,.61)))+.43*cos(dot(rim,vec2(1.316,-1.781)));
		float nibble=textureLod(earth,rim*.331,2.).g;
		float meander=clamp(.861+.389*growth+.61*nibble,.46,1.47);
		VERTEX.xz+=away.xz*along*(meander-1.);
		float relief=textureLod(lawn,VERTEX.xz*.79,1.).g;
		float rising=1.-smoothstep(.0,.32,abs(along));
		VERTEX.y+=.063*growth+.193*(relief-.11)+.039*sin(VERTEX.x*4.59+VERTEX.z*5.12);
		VERTEX.y=max(VERTEX.y,MODEL_MATRIX[3].y+.179*rising-.012);
		VERTEX.y=mix(VERTEX.y,MODEL_MATRIX[3].y-.057,smoothstep(.68,.96,along));
	}
	pos=VERTEX;
	// Signed offset to the adjacent river surface, even on a slope.
	float water=root.y+INSTANCE_CUSTOM.z;
	above=VERTEX.y-water;
	brine=1.-smoothstep(-7.96,-7.47,water);
	base_normal=normalize(NORMAL);
	hue=INSTANCE_CUSTOM.rgb;
}
void fragment(){
	if(dissolve>.001&&threshold(FRAGCOORD.xy)<dissolve)discard;
	vec3 normal=normalize(base_normal);
	vec2 uv=pos.xz+pos.y*vec2(.793,.446);
	vec3 mud=texture(earth,uv*.659).rgb;
	vec3 weed=texture(lawn,uv*.447).rgb;
	vec3 stone=texture(granite,uv*.793).rgb;
	vec2 lines=texture(furrow,uv*.659).xy-.5;
	vec2 cracks=texture(fissure,uv*.793).xy-.5;
	float warmth=clamp(.67*hue.y+.117*hue.x+.237*lines.y,.0,1.);
	float mark=.11*lines.x+.063*cracks.y+.091*mud.g;
	// Loose silt retains water higher than a smooth stone. Only a narrow
	// film at the waterline catches a hard specular reflection.
	float line=above-mark*.49+.022*cracks.x;
	float rise=(rocks?.104:.186)+.071*warmth+.037*weed.g;
	float wet=1.-smoothstep(.016,rise,line);
	float damp=max(.77*climate.y,wet);
	float film=(1.-smoothstep(-.015,.051,line))*(.87+.13*normal.y);
	float splash=1.-smoothstep(.039,.24,line);
	vec3 tone;
	if(rocks){
		float algae=smoothstep(.024,.117,mark+.031*normal.y+.069*hue.x-.038+.041*splash);
		vec3 rock=stone*mix(vec3(.471,.451,.417),vec3(.654,.663,.693),warmth);
		vec3 moss=mix(vec3(.373,.653,.321),vec3(.516,.531,.269),brine);
		tone=mix(rock,weed*moss,algae*(.578+.237*splash));
		normal=normalize(normal+vec3(cracks.x,cracks.y*.37,cracks.y)*.831);
	}else{
		float litter=smoothstep(.07,.227,weed.g+.19*lines.x+.07*cracks.y);
		vec3 sod=weed*mix(vec3(.572,.917,.471),vec3(.941,.916,.467),warmth);
		vec3 grit=mix(mud*vec3(.713,.647,.517),stone*.437,.374);
		tone=mix(grit,sod,(.381+.619*litter)*(1.-wet*.71));
		vec3 facing=normalize(cross(dFdy(pos),dFdx(pos)));
		if(facing.y<.0)facing=-facing;
		normal=normalize(mix(normal,facing,.617)+vec3(lines.x,.013,lines.y)*.963);
	}
	tone*=.967-.433*damp;
	tone=mix(tone,vec3(.053,.069,.036),.235*wet);
	// A discontinuous mineral lip survives above the last tide. Rain
	// dissolves the salt, leaving the darker algae layer below.
	float crest=abs(line-.176-.061*hue.y-.166*cracks.x);
	float salt=brine*(1.-climate.y)*(1.-smoothstep(.003,.047,crest));
	tone+=vec3(.102,.097,.081)*salt*smoothstep(.061,.224,stone.g+lines.y*.211);
	vec3 eye_normal=mat3(VIEW_MATRIX)*normal;
	NORMAL=dot(eye_normal,VIEW)>.0?eye_normal:-eye_normal;
	ALBEDO=tone;
	ROUGHNESS=.857-.432*damp-.219*film;
	SPECULAR=.223+.171*damp+.147*film;
}
