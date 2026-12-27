shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/east29_crops_mirror.gdshaderinc"
uniform vec4 wakes[6];
uniform bool rippling=false;
uniform float wave_clock=.0;
uniform float rain=.0;
uniform sampler2D silt:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bank:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D ripple:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D noon:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D dusk:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D stars:source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 phases=vec3(1.,.0,.0);
uniform vec3 solar=vec3(.71,.59,-.38);
uniform vec3 sky_tint=vec3(1.);
uniform float cloud=.0;
uniform float sky_power=.84;
uniform bool skies=false;
varying vec3 p;
varying vec2 size;
varying vec3 dye;
varying flat float district;
void vertex(){
	p=VERTEX;
	size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	dye=INSTANCE_CUSTOM.rgb;
	district=INSTANCE_CUSTOM.a;
}
vec3 panorama(vec3 r,float lod){
	vec2 uv=vec2(atan(r.x,-r.z)/TAU,acos(clamp(r.y,.0,1.))/PI);
	vec3 sky=vec3(.27,.431,.583);
	if(skies){
		sky=vec3(.0);
		if(phases.x>.001)sky+=phases.x*textureLod(noon,uv,lod).rgb;
		if(phases.y>.001)sky+=phases.y*textureLod(dusk,uv,lod).rgb*vec3(1.11,.864,.697);
		if(phases.z>.001)sky+=phases.z*textureLod(stars,uv,lod).rgb*vec3(.63,.81,1.22);
	}
	vec3 gray=vec3(.46,.57,.64)*(1.-.78*phases.z-.31*phases.y);
	return mix(min(sky,vec3(2.53)),gray,.86*cloud)*sky_power;
}
vec2 falling(vec2 pos,float clock,float rate){
	vec2 cell=floor(pos);
	float seed=seed_at(cell);
	vec2 offset=fract(pos)-.5+.33*(vec2(seed,seed_at(cell.yx+12.))-.5);
	float age=fract(clock*.983+seed*8.316);
	float amplitude=(1.-age)*smoothstep(.0,.811,rate*1.263-seed*.439);
	float gap=length(offset);
	float crest=(gap-age*.317)*61.;
	float height=sin(crest)*exp(-.039*crest*crest);
	return offset/(gap+.001)*height*amplitude*.239;
}
void fragment(){
	vec3 toward=CAMERA_POSITION_WORLD-p;
	float dist=length(toward);
	vec3 eye=normalize(toward);
	vec2 margin=(.5-abs(UV-.5))*size;
	float rim=min(margin.x,margin.y);
	float phase=TIME*.0137;
	vec2 wave=texture(ripple,p.xz*.27+vec2(phase,-phase)).xy-.5;
	vec2 crossing=texture(ripple,p.zx*.63-vec2(phase,.2*phase)).xy-.5;
	vec2 slope=(wave+.33*crossing)*(.036+.07*climate.x+.12*climate.y);
	if(district>1.5){
		float catspaw=sin(dot(p.xz,vec2(.446,.719))+TIME*.77);
		slope*=1.71+.467*catspaw;
		slope+=vec2(.013,.021)*cos(dot(p.xz,vec2(6.77,7.461))+TIME*1.983)*(.717+.27*catspaw);
	}
	if(dist<39.){
		float detail=1.-smoothstep(21.,39.,dist);
		if(rain>.016){
			slope+=detail*falling(p.xz*1.64,TIME*1.39,rain);
			if(dist<17.)slope+=falling(p.zx*2.093+4.617,TIME*1.949,rain)*.79*(1.-smoothstep(12.,17.,dist));
		}
		if(rippling){
			for(int i=0;i<6;i++){
				float age=wave_clock-wakes[i].z;
				vec2 v=p.xz-wakes[i].xy;
				if(wakes[i].w>0. && age>=.0 && age<2.43 && dot(v,v)<4.){
					float radius=length(v);
					float cycle=(radius-.614*age)*27.;
					float wake=sin(cycle)*exp(-.024*cycle*cycle)*(.226*exp(-1.328*age));
					slope+=detail*v/(radius+.001)*wake*wakes[i].w;
				}
			}
		}
	}
	vec3 up=normalize(vec3(slope.x,1.,slope.y));
	vec3 r=reflect(-eye,up);
	vec3 sky=panorama(r,2.08+2.93*smoothstep(36.,261.,dist)+2.1*climate.y);
	float sun=pow(max(.0,dot(solar,r)),413.)*(1.-cloud)*phases.x;
	float fresnel=pow(1.-max(.0,dot(eye,up)),3.7);
	float glare=mix(.146,.91,fresnel);
	vec3 soil=texture(silt,p.xz*.274+slope*.21).rgb;
	vec3 wet=texture(bank,p.xz*.537-slope*.41).rgb;
	float edge=1.-smoothstep(.032,.34,rim-.53*wet.r);
	if(district>1.5){
		float scallop=.621+.186*sin(p.x*.87+p.z*1.29)+.514*soil.g+.33*wet.g;
		edge=1.-smoothstep(-.198,.73,rim-scallop);
	}
	vec3 dirt=mix(vec3(.127,.091,.034),vec3(.077,.123,.081),dye.z);
	vec3 bottom=mix(dirt*1.55,soil,.38);
	if(district>1.5){
		vec3 silt_color=mix(vec3(.081,.144,.119),vec3(.067,.094,.044),dye.z);
		bottom=mix(silt_color,bottom,edge+.087);
	}
	vec2 cuts=UV*size/.38;
	float stripe=cos(TAU*cuts.x);
	float doting=smoothstep(-.41,.41,stripe)*(.5+.5*sin(TAU*cuts.y));
	float growth=dye.y*mix(.783,1.,dye.x);
	bottom*=.84-.39*growth*doting;
	float calm=1.-.83*edge;
	if(dist<24. && rim<1.21 && dye.y<.71){
		vec2 mote=p.xz*47.;
		float mat=seed_at(floor(mote));
		float weed=smoothstep(.49,.976,mat+wet.g*.59)*smoothstep(.21,.61,wet.g);
		float leaf=1.-smoothstep(.23,.413,length(fract(mote)-.5));
		float film=leaf*weed*(1.-smoothstep(.32,1.11,rim));
		bottom=mix(bottom,vec3(.163,.234,.053),film);
		calm*=1.-film*.73;
	}
	float shade=(.91-.11*growth)*calm;
	// Aerial coverage matches the same 38 cm planted rows as the near blades.
	float canopy=smoothstep(.47,.79,growth);
	float shoot=smoothstep(.28,.48,growth)*(1.-canopy);
	float distant=smoothstep(13.,46.,dist)*(1.-edge);
	float row=.5+.5*cos(6.28*cuts.x);
	float tip=.57+.43*row;
	float ripple_hue=.92+.076*sin(p.x*.546+p.z*.332-TIME*1.29)+.05*sin(p.x*.16-p.z*.396);
	vec3 stand=mix(vec3(.117,.281,.046)*tip,vec3(.572,.349,.056)*(.81+.156*tip),canopy);
	float wild=clamp((.691*canopy+.387*shoot)*distant,.0,.9);
	vec3 reflected=(sky*glare+vec3(1.23,.912,.613)*sun*.4)*shade;
	if(district>1.5){
		reflected*=vec3(.731,.842,.781);
		if(near_bank&&district<4.5&&dist<109.){
			vec4 echo=bank_copy(p,r,district);
			float amb=.047+sky_power*(.71*phases.x+.191*phases.y);
			float weight=echo.a*(1.-smoothstep(71.,109.,dist))*.924;
			reflected=mix(reflected,(echo.rgb*amb+.061*sky)*glare*shade,weight);
		}
	}
	ALBEDO=mix(mix(bottom*(1.-glare),wet*.579,edge),stand*ripple_hue,wild);
	EMISSION=reflected*(1.-wild)*min(sky_tint+vec3(.17),vec3(1.));
	NORMAL=normalize(mat3(VIEW_MATRIX)*up);
	SPECULAR=mix(district>1.5?.251:.461,.146,edge)*(1.-wild);
	ROUGHNESS=mix(.16+.179*climate.y,.72,edge);
}
