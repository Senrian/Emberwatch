shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/east29_crops_geology.gdshaderinc"
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D detail:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D mineral:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D vegetation:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D woodland:hint_default_white,filter_linear_mipmap,repeat_disable;
uniform sampler2D alpine_wood:hint_default_white,filter_linear_mipmap,repeat_disable;
uniform sampler2D western_wood:hint_default_white,filter_linear_mipmap,repeat_disable;
instance uniform float panel_scale=1.;
varying vec3 p;
varying vec3 upward;
varying vec4 joint;
varying flat float warmth;
varying flat float edge;
varying float dist;
float clouds(vec2 uv){
	vec2 i=floor(uv);
	vec2 t=fract(uv);
	t=t*t*(3.-2.*t);
	return mix(mix(seed_at(i),seed_at(i+vec2(1.,0.)),t.x),
	mix(seed_at(i+vec2(.0,1.)),seed_at(i+1.),t.x),t.y);
}
void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	float distance_to_eye=distance(origin,CAMERA_POSITION_WORLD);
	float far_end=mix(1380.,2270.,smoothstep(62.,90.,tree_range))*panel_scale;
	edge=1.-smoothstep(.876*far_end,far_end,distance_to_eye);
	warmth=INSTANCE_CUSTOM.r;
	joint=COLOR;
	p=VERTEX;
	upward=NORMAL;
	dist=distance(p,CAMERA_POSITION_WORLD);
	if(edge<.001)VERTEX=origin;
}
void fragment(){
	if(edge<.999&&threshold(FRAGCOORD.xy)>edge)discard;
	vec3 norm=normalize(upward);
	vec3 weight=pow(abs(norm),vec3(6.));
	weight/=max(.0001,dot(weight,vec3(1.)));
	float tidal=smoothstep(3260.,3860.,p.z);
	float fracture=1.-smoothstep(.051,.34,joint.g);
	float coarse=clouds((p.xz+p.y*vec2(.29,.67))*.025);
	float dust=clouds((p.xz+p.y*vec2(.117,.831))*.118);
	vec2 tilt=vec2(.089*joint.b+.413*coarse,.431*coarse+.123*dust);
	vec2 uvx=p.zy*.133+tilt;
	vec2 uvz=p.xy*.16+tilt*.917;
	vec2 uvy=p.xz*.162+tilt*.64;
	vec3 geo=texture(stone,uvx).rgb*weight.x+texture(stone,uvy).rgb*weight.y+texture(stone,uvz).rgb*weight.z;
	vec2 band=vec2(.681*p.x+.319*p.z,.547*p.y+.137*p.x-.119*p.z);
	vec3 bed=texture(mineral,band*.041+tilt*.319).rgb;
	vec3 grass=texture(vegetation,uvy+tilt*.169).rgb;
	vec2 atlas_uv=(p.xz+vec2(2.,1026.))/(vec2(textureSize(woodland,0))*4.);
	vec2 shade=texture(woodland,atlas_uv).rg;
	if(p.z< -1024.)shade=texture(alpine_wood,(p.xz-vec2(4094.,-4098.))/vec2(10244.,3076.)).rg;
	bool south=p.x<.0 && p.z>=4096.;
	if(south)shade=texture(western_wood,(p.xz-vec2(-4098.,4094.))/vec2(4100.,3076.)).rg;
	float curve=rock_exposure(shade.g);
	float moss=smoothstep(.317,.948,norm.y+.146*dust+.184*fracture-.17*warmth);
	float cast=.41*coarse+.196*warmth+.241*dust+.153*joint.b;
	vec3 face=fieldstone(geo,bed,grass,norm.y,curve,cast,dust,tidal,dist);
	if(south){
		float salt=1.-smoothstep(7.,89.,p.y);
		float iron=smoothstep(.591,.914,.63*coarse+.217*warmth+.213*dust+.217*salt);
		float drainage=clouds((p.xz+p.y*vec2(.097,.073))*.174);
		float stain=smoothstep(.513,.849,drainage+.127*dust-.171*curve);
		vec3 lime=mix(vec3(.971,1.046,1.096),vec3(1.25,1.143,1.043),warmth);
		face*=mix(lime,vec3(1.591,1.059,.761),iron)*(1.-.227*stain);
		moss*=.937-.479*salt;
	}
	face*=.671+.399*joint.r+.141*joint.b;
	face*=1.-fracture*.227;
	face=mix(face,face*vec3(.648,.667,.697),step(.51,joint.a)*.689);
	float seam=sin((band.y+tilt.y*.611+joint.b*.73)*(2.37+warmth*.379));
	float line=1.-smoothstep(.017,.164,abs(seam));
	face*=1.-line*(1.-smoothstep(38.,171.,dist))*.123;
	vec3 leaves=grass*vec3(.427,.714,.513);
	face=mix(face,leaves,moss*.829);
	if(!south)face=weathered_face(face,p,norm.y,1.-curve,coarse,dist);
	if(p.y>569.){
		float depth=smoothstep(663.,848.,p.y+41.*norm.z+52.*(coarse-.5)+49.*fracture);
		depth*=smoothstep(.41,.913,norm.y+.117*dust+.139*fracture);
		face=mix(face,vec3(.432,.521,.673)*(.817+.43*dust+.119*bed.g),depth);
	}
	face*=mix(.697,1.,shade.r);
	float stain=(1.-smoothstep(-6.7,-3.4,p.y))*.76;
	float wet=max(climate.y,stain);
	if(dist<218.){
		vec2 dx=texture(detail,uvx).rg-.5;
		vec2 dy=texture(detail,uvy).rg-.5;
		vec2 dz=texture(detail,uvz).rg-.5;
		vec3 delta=vec3(.0,dx.y,dx.x)*weight.x+vec3(dy.x,.0,dy.y)*weight.y+vec3(dz,.0)*weight.z;
		norm=normalize(norm+delta*1.173*(1.-smoothstep(37.,218.,dist)));
	}
	vec3 normal=normalize(mat3(VIEW_MATRIX)*norm);
	NORMAL=dot(normal,VIEW)<.0?-normal:normal;
	ALBEDO=max(face,vec3(.001))*(1.-.26*wet);
	ROUGHNESS=.866-.33*wet;
	SPECULAR=.243+.17*wet;
}
