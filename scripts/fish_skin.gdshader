shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 dorsum:source_color;
uniform vec4 flank:source_color;
uniform vec4 belly:source_color;
uniform vec4 fins:source_color;
uniform int pattern;
uniform float vigor=.7;
uniform float phase;
uniform float length_m;
varying vec3 local;
float dice(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.3);
	return fract((q.x+q.y)*q.z);
}
float dots(vec2 uv) {
	vec2 cell=floor(uv);
	vec2 spot=vec2(dice(cell),dice(cell+127.77))*.61+.21;
	return (1.-smoothstep(.073,.195,length(fract(uv)-spot)))*smoothstep(.31,.84,dice(cell+1.637));
}
void vertex(){
	local=VERTEX;
	float along=clamp(VERTEX.z/length_m+.5,.0,1.);
	float bend=pow(smoothstep(.19,1.,along),1.94);
	float drive=TIME*(6.+10.7*vigor)+phase;
	float swing=sin(6.14*along-drive)*length_m*.115*vigor;
	VERTEX.x+=swing*bend;
	VERTEX.y+=length_m*.017*sin(5.13*along-drive*.64)*bend;
	NORMAL.z-=cos(6.14*along-drive)*.77*bend*NORMAL.x;
	if(UV2.x>.5){
		VERTEX.x+=sin(drive*.63+UV.y*1.8)*.017*UV.y*sign(VERTEX.x);
	}
}
void fragment(){
	vec3 tone=vec3(1.);
	float relief=.0;
	if(UV2.x>.5){
		float thread=pow(.5+.5*cos(127.*UV.x+1.7*sin(2.81*UV.y)),4.);
		tone=fins.rgb*(.59+.31*UV.y+.29*thread);
		tone=mix(tone,flank.rgb,.36*(1.-UV.y));
		if(pattern==2)tone*=1.-.54*dots(UV*vec2(14.,4.7));
		relief=thread*.53;
	} else {
		float along=UV.x;
		float vertical=UV.y;
		float head=1.-smoothstep(.182,.269,along);
		float lat=vertical-.028*sin(along*6.283);
		vec3 base=mix(belly.rgb,flank.rgb,smoothstep(.06,.49,lat));
		tone=mix(base,dorsum.rgb,smoothstep(.45,.953,lat));
		float band=exp(-pow(abs(lat-.545)*9.,2.));
		if(pattern==2){
			float stipple=dots(vec2(along*43.,vertical*9.45));
			tone=mix(tone,vec3(.62,.154,.175),.81*band*smoothstep(.11,.29,along));
			tone*=1.-stipple*smoothstep(.29,.75,vertical)*.901;
		} else if(pattern==5){
			float stripe=sin(112.*along+1.7*sin(lat*26.+5.*along));
			tone*=1.-.71*smoothstep(.08,.4,stripe)*smoothstep(.57,.89,lat)*(1.-head);
		} else if(pattern==4){
			tone*=1.-.67*dots(vec2(31.*along,vertical*8.6))*smoothstep(.25,.63,vertical);
		}
		vec2 coord=vec2(along,vertical)*(pattern==1?vec2(24.,8.):vec2(58.,17.));
		coord.x+=floor(mod(coord.y,2.))*.5;
		vec2 facet=(fract(coord)-.5)*vec2(.68,1.);
		float edge=length(facet);
		float glint=(.65+.38*dice(floor(coord)))*smoothstep(.24,.49,edge);
		relief=(1.-head)*glint;
		tone*=1.-.28*relief;
		tone+=vec3(.081,.103,.099)*smoothstep(.74,.84,glint)*(.84+.16*vertical)*(1.-head);
		float gill=abs(along-.222+.094*pow(abs(vertical-.49)*1.54,2.));
		tone*=1.-.53*(1.-smoothstep(.001,.007,gill))*smoothstep(.02,.31,vertical)*(1.-smoothstep(.74,.92,vertical));
		float jaw=abs(vertical-.41-.94*along);
		tone*=1.-.78*(1.-smoothstep(.006,.039,jaw))*(1.-smoothstep(.071,.122,along));
		float lateral=1.-smoothstep(.002,.017,abs(lat-.494));
		tone*=1.-.185*lateral*(1.-head);
	}
	float f=pow(1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.),2.73);
	ALBEDO=tone+f*vec3(.059,.083,.084);
	ROUGHNESS=.283+.20*relief;
	METALLIC=.186;
	SPECULAR=.684;
}
