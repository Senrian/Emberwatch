shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/atmosphere_clouds.gdshaderinc"
uniform sampler2D elevation:filter_linear,repeat_disable;
uniform sampler2D stripe:filter_linear,repeat_disable;
uniform sampler2D grass:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D crags:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D dirt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normals_lawn:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normals_cliff:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float wetness=.0;
varying vec3 p;
varying vec3 n;
varying float d;
const vec2 DOMAIN=vec2(6148.,11268.);
const vec2 ORIGIN=vec2(14334.,-4098.);
float survey(vec2 uv){return textureLod(elevation,uv,.0).r;}
#include "res://scripts/east30_marches_profile.gdshaderinc"
void vertex(){
	vec2 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	vec2 coords=(pos-ORIGIN)/DOMAIN;
	VERTEX=profile_vertex(VERTEX.xz,MODEL_MATRIX[3].xz,coords,survey(coords));
	p=VERTEX+MODEL_MATRIX[3].xyz;
	coords=(p.xz-ORIGIN)/DOMAIN;
	vec2 dx=vec2(4.,0.)/DOMAIN;
	vec2 dz=vec2(0.,4.)/DOMAIN;
	n=normalize(vec3(survey(coords-dx)-survey(coords+dx),8.,survey(coords-dz)-survey(coords+dz)));
	NORMAL=n;
	d=distance(CAMERA_POSITION_WORLD,p);
}
void fragment(){
	vec2 q=p.xz;
	vec4 m=texture(stripe,(q-ORIGIN)/DOMAIN);
	float sand=max(m.g,1.-smoothstep(-6.,5.,p.y));
	float stony=smoothstep(.035,.32,1.-n.y+(m.a-.5)*.067);
	vec2 warp=.147*q+.44*m.ba;
	vec3 rough=texture(crags,q*.008).rgb;
	vec3 lawn=texture(grass,warp).rgb;
	vec3 pasture=mix(lawn*vec3(.94,1.13,.7),texture(moss,.054*q).rgb,.3+.26*m.b);
	float sun=smoothstep(.31,.72,m.b);
	pasture*=mix(vec3(.63,.86,.82),vec3(1.45,1.17,.65),sun);
	vec3 desert=texture(gravel,.14*q).rgb*vec3(1.32,.84,.52);
	vec3 rock=texture(stone,(q+vec2(p.y*.43,p.y))*.066).rgb;
	float strata=sin(p.y*.52+m.a*9.)+.21*sin(p.y*3.3+m.b*12.);
	rock*=mix(vec3(.87,.86,.73),vec3(1.43,.63,.37),m.g)*(.96+.11*strata);
	vec3 color=mix(mix(pasture,desert,sand),rock,stony);
	color*=.71+rough*.81+.24*m.a;
	float gap=m.r*63.75;
	vec3 clay=texture(dirt,.191*q).rgb;
	float shoulders=1.-smoothstep(3.42,5.75,gap+1.63*(clay.g-.27)+.52*(m.a-.55));
	float tyre=1.-smoothstep(.26,.73,abs(gap-1.46));
	float crown=1.-smoothstep(.29,1.02,gap);
	vec3 road=clay*vec3(1.43,1.12,.86)*(.82+m.b*.47);
	road=mix(road,pasture,crown*(.15+.27*m.a)*(1.-sand));
	color=mix(color,road*(1.-tyre*.25),shoulders);
	float wet=max(wetness,1.-smoothstep(-8.,-5.,p.y));
	float detail=1.-smoothstep(18.,135.,d);
	vec3 surf=normalize(n);
	if(detail>.001){
		vec2 t=mix(texture(normals_lawn,warp).xy,texture(normals_cliff,.118*q).xy,max(stony,shoulders*.42))-.5;
		surf=normalize(surf+vec3(t.x,0.,t.y)*detail*.65);
	}
	NORMAL=normalize(mat3(VIEW_MATRIX)*surf);
	ALBEDO=color*atmosphere_shade(p)*(1.-.271*wet);
	ROUGHNESS=clamp(.91-.31*wet-.26*wet*tyre,.28,.99);
	SPECULAR=.24+.25*wet;
}
