shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D bark : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D seams : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D moss : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float reach=348.;
uniform bool fitted=false;
uniform sampler2D elevation:filter_linear,repeat_disable;
uniform int habit=0;
uniform bool forest=false;
instance uniform float detail_load=1.;
uniform bool pull=false;
varying vec3 p;
varying vec3 n;
varying vec3 ink;
varying float part;
varying float shade;
varying float edge;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	p=VERTEX;
	n=NORMAL;
	part=COLOR.a;
	float local_y=VERTEX.y-base.y;
	float span=length(p.xz-base.xz);
	float seed=INSTANCE_CUSTOM.b;
	float height=habit==0?13.5:(habit==5?16.9:7.5);
	float crown=smoothstep(.37,height,local_y);
	float wave=gust(p.xz,TIME);
	float turn=sin(dot(p.xz,vec2(.81,.47))-TIME*1.339);
	float leaf=step(.412,part)*(1.-step(.714,part));
	float ripple=sin(p.x*3.12+p.y*5.13+p.z*2.7-TIME*4.19);
	float swing=wave*(.116*crown+.047*smoothstep(.17,3.,span));
	if(habit==2)swing*=1.76;
	if(habit==4){
		float whip=(1.-smoothstep(.31,5.,local_y))*smoothstep(.39,1.83,span);
		swing+=whip*(.21*wave+.131*turn);
	}
	swing+=leaf*(.029*turn+.018*ripple);
	if(habit==7)swing*=.38*smoothstep(.013,.21,local_y);
	if(fitted && base.x>=.0 && local_y<2.3 && part<.34){
		// Root flares and clustered bamboo should follow the same 4 m
		// surface under each toe. Keep limbs and standing trunks upright.
		vec2 metres=vec2(textureSize(elevation,0))*4.;
		vec2 uv=(p.xz+vec2(2.,1026.))/metres;
		vec2 base_uv=(base.xz+vec2(2.,1026.))/metres;
		float height_shift=4.*(textureLod(elevation,uv,.0).r-textureLod(elevation,base_uv,.0).r);
		VERTEX.y+=clamp(height_shift,-2.24,2.24)*(1.-smoothstep(.0,2.3,local_y));
		swing*=smoothstep(.0,1.23,local_y);
	}
	VERTEX+=vec3(swing,.023*turn*leaf+.011*wave*crown,.41*swing);
	if(part>.392)n=normalize(n+vec3(-swing*.244,.64,.0));
	float age=INSTANCE_CUSTOM.r;
	bool picked=age>1.5;
	if(picked)age-=2.;
	float maturity=INSTANCE_CUSTOM.g;
	ink=COLOR.rgb;
	if(leaf>.0){
		ink*=mix(vec3(.79,.879,.861),vec3(1.176,1.19,.91),age);
		float autumn=habit==5?smoothstep(.54,.92,maturity):0.;
		ink=mix(ink,vec3(.371,.104,.017)*(.83+.171*seed),autumn*.77);
	}
	shade=.71+.21*smoothstep(.03,1.67,local_y)+.14*crown;
	float range_factor=mix(.76,1.,smoothstep(61.,92.,tree_range));
	float distance_to_eye=distance(CAMERA_POSITION_WORLD,base);
	edge=1.-smoothstep((.746+.09*seed)*reach*range_factor,reach*range_factor,distance_to_eye);
	if(forest){
		edge=detail_load*smoothstep(-7.,7.,handover(base)-distance_to_eye);
		if(edge<.001)VERTEX=base;
	}
	if(picked){
		if(pull)VERTEX=base+(VERTEX-base)*vec3(.28,.117,.28);
		else if(part>.714 || (part>.289&&part<.331))VERTEX=base;
	}
}
void fragment(){
	if(edge<.999 && threshold(FRAGCOORD.xy)>edge)discard;
	vec3 up=normalize(n);
	vec3 c=ink;
	float rough=.814-.269*climate.y;
	float wet=climate.y;
	float detail=1.-smoothstep(.009,.19,max(fwidth(UV.x),fwidth(UV.y)));
	float blade=abs(UV.x-.5);
	float vein=1.-smoothstep(.0,.053,blade);
	if(part<.147){
		vec2 uv=UV*vec2(1.36,.794);
		vec3 wood=texture(bark,uv).rgb;
		vec2 split=texture(seams,uv).xy-.5;
		vec3 lichen=texture(moss,p.xz*.51+vec2(.729,.217)*p.y).rgb;
		c=mix(c*.76,wood,.47);
		c=mix(c,lichen*vec3(.83,.97,.37),.31*smoothstep(.15,.37,lichen.g));
		if(habit==0){
			float scar=fract(UV.y*5.64+.07*sin(UV.x*19.)+.16*split.x+.13*sin(UV.x*43.98+UV.y*2.17));
			float cut=smoothstep(.62,.87,scar)*(1.-smoothstep(.89,1.,scar));
			c*=.819+.169*cos(13.*scar)-.29*cut;
			c+=vec3(.091,.066,.046);
		}
		vec3 side=normalize(cross(up,vec3(.131,.957,.017)));
		up=normalize(up+.814*(side*split.x+cross(side,up)*split.y));
	}else if(part<.34){
		c*=.919+.096*cos(UV.x*71.73+UV.y*.51);
		if(habit==2){
			float cut=pow(.5+.5*cos(15.47*UV.y),12.);
			c+=vec3(.094,.127,.027)*cut;
		}
	}else if(part<.714){
		float rib=pow(.5+.5*cos(93.*UV.y-17.*blade+.91*sin(UV.y*33.)),7.);
		float sheen=.19*vein+.046*cos(43.*blade)+.114*rib;
		c*=.964+sheen*detail;
		if(habit==5){
			// Flattened sprays of dawn redwood. Irregular gaps expose
			// the fine terminal twigs only where the teeth can resolve.
			float row=UV.y*17.7-blade*3.31+.179*sin(UV.y*31.31);
			float tooth=fract(row);
			float edge_gap=smoothstep(.006,.226,blade);
			float hole=(1.-smoothstep(.147,.383,tooth))*edge_gap;
			float close=1.-smoothstep(.086,.793,fwidth(row));
			if(hole*close>.319)discard;
			c*=.74+.161*tooth*detail+.23*vein;
			c=mix(c,vec3(dot(c,vec3(.22,.741,.04))),.153);
		}
		if(habit==1){
			float thread=abs(sin(UV.y*267.+3.13*blade+.41*sin(UV.y*39.)));
			c*=.973+detail*(.061*thread+.17*vein);
		}
		BACKLIGHT=c*.409;
	}else{
		float pore=seed_at(floor(UV*vec2(82.,56.)));
		c*=.924+.136*pore*detail;
		rough=.569-.186*wet;
		if(habit==7 && part>.87){
			float line=sin(78.57*UV.x+1.82*sin(14.*UV.y)+.63*pore);
			float stripe=smoothstep(.19,.47,line);
			c*=.843+.387*sin(PI*UV.y);
			c=mix(c,vec3(.027,.117,.019),stripe*.87);
		}
	}
	ALBEDO=c*shade*(1.-.267*wet);
	vec3 local=normalize(mat3(VIEW_MATRIX)*up);
	NORMAL=dot(local,VIEW)<.0?-local:local;
	ROUGHNESS=rough;
	SPECULAR=.216;
}
