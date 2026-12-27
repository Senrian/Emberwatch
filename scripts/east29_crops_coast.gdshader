shader_type spatial;
render_mode cull_disabled,world_vertex_coords,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D chalk:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D strata:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wash:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pores:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 mineral:source_color;
uniform float wave_clock=.0;
varying vec3 point;
varying vec3 norm;
varying float type;
void vertex(){
	point=VERTEX;
	norm=NORMAL;
	type=COLOR.a;
}
float sample_stone(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(seed_at(i),seed_at(i+vec2(1.,0.)),f.x),mix(seed_at(i+vec2(0.,1.)),seed_at(i+1.),f.x),f.y);
}
void fragment(){
	vec3 p=point;
	vec3 n=normalize(norm);
	float d=distance(p,CAMERA_POSITION_WORLD);
	float high=p.y+8.;
	vec3 w=pow(abs(n),vec3(4.1));
	w/=max(.001,w.x+w.y+w.z);
	float basalt=step(.57,type)*(1.-step(.76,type));
	float reef=step(.76,type);
	vec2 uv=vec2(.51*p.x-.71*p.z,p.y+.067*p.x);
	float big=sample_stone(uv*.37);
	float fault=sample_stone(uv*vec2(1.781,.581));
	vec3 noise=texture(chalk,p.xz*.067+p.y*vec2(.073,.124)).rgb;
	vec3 p0=p*(.219+.081*reef)+vec3(.081,.036,.071)*(noise.r-.21);
	vec3 geode=texture(chalk,p0.zy).rgb*w.x+texture(chalk,p0.xz).rgb*w.y+texture(chalk,p0.xy).rgb*w.z;
	vec3 wet=texture(wash,uv*.316+noise.r*.09).rgb;
	vec3 green=texture(moss,(p.xz+p.y*vec2(.639,.473))*.191).rgb;
	float layer=high*3.17+p.x*.472-p.z*.31+1.713*big+.781*fault;
	float seam=1.-smoothstep(.13,.29,abs(sin(layer)));
	float detail=1.-smoothstep(.19,.89,fwidth(layer));
	float pores_mask=1.-smoothstep(.73,3.64,high+wet.g*2.69);
	vec3 band=mix(geode,wet,.14+.59*pores_mask+.16*reef);
	vec3 color=mix(COLOR.rgb,mineral,.59)*band*1.86;
	color*=.746+.29*big+.207*fault;
	color*=1.-.173*seam*detail*(1.-basalt);
	if(basalt>.5){
		float ash=dot(band,vec3(.343,.512,.145));
		color=mix(color*.643,ash*vec3(.286,.337,.413),.816);
		float seam_line=1.-smoothstep(.071,.157,abs(fract(layer*.117)-.164));
		color*=1.-seam_line*detail*.127;
	}
	if(reef>.5){
		float lime=dot(band,vec3(.27,.483,.247));
		color=mix(color,lime*vec3(1.399,1.264,1.049),.59+.29*fault);
		float cells=sample_stone(p.xz*9.13+vec2(.7,1.15)*p.y);
		color*=mix(1.,.639,detail*smoothstep(.63,.93,cells));
	}
	if(type<.56){
		float luma=dot(color,vec3(.37,.543,.087));
		color=mix(color,vec3(.98,1.029,1.11)*luma,.371+.33*(1.-mineral.b));
	}
	float lip=smoothstep(1.74,4.11,high)*(1.-basalt*.62);
	float turf=smoothstep(.48,.798,n.y+.37*(big-.61)+.37*(green.r-.34))*lip;
	color=mix(color,green*vec3(.483,.798,.416),turf*.919);
	float tracks=smoothstep(.679,.844,fault)*smoothstep(.0,.73,noise.g);
	color=mix(color,color*vec3(.59,.416,.27),tracks*.84);
	float tide=.075*sin(wave_clock*1.34+p.x*.17+p.z*.11)+.039*sin(wave_clock*.83+p.z*.41-p.x*.14);
	float swash=tide+.081+.16*noise.g+.091*sin(.61*p.x+.41*p.z+wave_clock*2.13);
	float salt=1.-smoothstep(.29,2.11,abs(high-.64)+.73*big);
	float slick=1.-smoothstep(.17,.939,high-swash-.39*wet.g);
	float algal=1.-smoothstep(.29,.94,abs(high-.371)-.32*fault);
	color=mix(color,color*vec3(.53,.714,.373),algal*.691);
	color*=1.-.43*slick-.118*salt-.163*climate.y;
	float foam=(1.-smoothstep(.027,.216,abs(high-swash)))*smoothstep(.15,.59,fault+wet.r);
	color=mix(color,vec3(.548,.616,.592),foam*.681);
	if(d<171.){
		vec2 cracks=texture(strata,p0.zy).xy*w.x+texture(strata,p0.xz).xy*w.y+texture(strata,p0.xy).xy*w.z-.5;
		vec2 relief=texture(pores,uv*.473).xy-.5;
		vec2 split=mix(cracks,relief,pores_mask*.861);
		vec3 along=normalize(cross(n,vec3(.063,.943,.115)));
		n=normalize(n+(split.x*along+split.y*cross(along,n))*1.371);
	}
	vec3 normal=normalize(mat3(VIEW_MATRIX)*n);
	NORMAL=dot(normal,VIEW)<.0?-normal:normal;
	ALBEDO=color;
	ROUGHNESS=clamp(.873-.44*slick-.209*climate.y+.103*turf,.17,.986);
	SPECULAR=.239+.246*slick;
}
