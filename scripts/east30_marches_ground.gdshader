shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/atmosphere_clouds.gdshaderinc"
#include "res://scripts/east30_paving.gdshaderinc"
#include "res://scripts/east29_crops_geology.gdshaderinc"
uniform sampler2D elevation:filter_linear,repeat_disable;
uniform sampler2D stripe:filter_linear,repeat_disable;
uniform sampler2D channels:filter_linear,repeat_disable;
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D woodshade:hint_default_white,filter_linear_mipmap,repeat_disable;
uniform sampler2D settlements:filter_nearest,repeat_disable;
uniform sampler2DArray villages:filter_linear_mipmap,repeat_disable;
uniform vec2 squares[8];
uniform bool inhabited=false;
uniform sampler2D grass:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D crags:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D snow:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D drifts:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D dirt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normals_lawn:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normals_cliff:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 sunward=vec3(.403,.71,.592);
uniform float wetness=.0;
varying vec3 p;
varying vec3 n;
varying float distance_m;
varying vec2 shade;
const vec2 DOMAIN=vec2(10244.,3076.);
const vec2 ORIGIN=vec2(4094.,-4098.);
float survey(vec2 uv){return textureLod(elevation,uv,.0).r;}
#include "res://scripts/east30_marches_profile.gdshaderinc"
float field_noise(vec2 at){
	vec2 i=floor(at);
	vec2 f=fract(at);
	f=f*f*(3.-2.*f);
	return mix(mix(atmosphere_hash(i),atmosphere_hash(i+vec2(1.,0.)),f.x),
		mix(atmosphere_hash(i+vec2(.0,1.)),atmosphere_hash(i+1.),f.x),f.y);
}
void vertex(){
	vec2 xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	vec2 uv=(xz-ORIGIN)/DOMAIN;
	vec2 dx=vec2(4.,.0)/DOMAIN;
	vec2 dz=vec2(.0,4.)/DOMAIN;
	VERTEX=profile_vertex(VERTEX.xz,MODEL_MATRIX[3].xz,uv,survey(uv));
	float h=VERTEX.y;
	xz=MODEL_MATRIX[3].xz+VERTEX.xz;
	uv=(xz-ORIGIN)/DOMAIN;
	vec4 samples=vec4(survey(uv-dx),survey(uv+dx),survey(uv-dz),survey(uv+dz));
	n=normalize(vec3(samples.x-samples.y,8.,samples.z-samples.w));
	p=vec3(xz.x,h,xz.y);
	NORMAL=n;
	distance_m=distance(CAMERA_POSITION_WORLD,p);
	float dark=.0;
	if(sunward.y>.013&&sunward.y<.93){
		float reach=11.;
		for(int i=0;i<7;i++){
			float rise=(survey(uv+sunward.xz*reach/DOMAIN)-h-1.2)/reach;
			dark=max(dark,rise-sunward.y);
			reach*=2.283;
		}
	}
	shade.x=1.-.441*smoothstep(.01,.46,dark);
	shade.y=1.-clamp((dot(samples,vec4(.25))-h)*.081,-.084,.183);
}
void fragment(){
	vec2 pos=p.xz;
	vec2 uv=(pos-ORIGIN)/DOMAIN;
	vec3 slope=normalize(n);
	vec2 cover=texture(woodshade,uv).rg;
	float relief=rock_exposure(cover.g);
	float cloud=.56*field_noise(pos*.0049)+.284*field_noise(pos*.0167)+.156*field_noise(pos*.057);
	float grain=.49*field_noise(pos*.18)+.51*field_noise(pos*.671);
	float rough=.137*(cloud-.5)+.089*(grain-.5)+.087*(relief-.5);
	float steep=1.-slope.y;
	float cliff=smoothstep(.107,.359,steep+rough);
	float winter=p.y+121.*(cloud-.5)-104.*slope.z+78.*(1.-relief);
	float snowline=smoothstep(738.,926.,winter)*(1.-smoothstep(.337,.671,steep-rough));
	float high=smoothstep(297.,638.,p.y);
	float wetbank=texture(channels,uv).r*255.;
	float edge=1.-smoothstep(125.,146.,wetbank+11.*(grain-.5));
	edge=max(edge,1.-smoothstep(-4.,-.2,p.y));
	float near_value=1.-smoothstep(42.,278.,distance_m);
	vec2 short_uv=mat2(vec2(.826,.563),vec2(-.563,.826))*pos*.219;
	vec3 ground=texture(grass,short_uv).rgb;
	vec3 grassland=texture(moss,pos*.051+vec2(.351,.19)).rgb;
	vec3 dust=texture(dirt,pos*.269).rgb;
	vec3 turf=mix(grassland,ground,.306+.316*near_value);
	vec3 pigment=mix(vec3(.413,.691,.484),vec3(.893,1.113,.715),smoothstep(.11,.91,cloud));
	vec3 hay=mix(vec3(.111,.182,.051),vec3(.243,.261,.083),smoothstep(.39,.79,cloud+grain*.21));
	vec3 meadow=mix(turf*pigment,hay,.199+.23*high);
	meadow*=.657+.441*cloud+.164*grain;
	float fleece=smoothstep(.231,.712,cloud)*smoothstep(.59,.87,grain);
	meadow=mix(meadow,vec3(.379,.327,.141),.159*fleece);
	if(edge>.001){
		vec3 chips=texture(gravel,pos*.283).rgb;
		vec3 clay=mix(dust*vec3(.594,.634,.58),chips*vec3(.639,.683,.593),.319+.47*grain);
		meadow=mix(meadow,clay,edge*(.839+.151*cloud));
	}
	vec3 rock=meadow;
	if(cliff>.001){
		vec3 axis=pow(abs(slope),vec3(4.));
		axis/=max(.001,dot(axis,vec3(1.)));
		vec2 plane=vec2(dot(pos,vec2(.613,-.79)),p.y+.239*p.x-.153*p.z);
		vec2 warp=vec2(.74*cloud+.17*grain,.29*cloud+.089*relief);
		vec3 granular=texture(stone,p.zy*.073).rgb*axis.x+
			texture(stone,p.xz*.13).rgb*axis.y+texture(stone,p.xy*.089).rgb*axis.z;
		vec3 ridge=texture(crags,plane*.0129+warp*.43).rgb;
		vec3 bed=texture(stone,vec2(plane.x*.0031+cloud*.214,plane.y*.0047+relief*.016)).rgb;
		vec3 marble=fieldstone(granular,ridge,meadow,slope.y,relief,cloud,grain,.0,distance_m);
		float face=dot(bed,vec3(.247,.589,.164));
		marble=mix(marble,marble*vec3(.671,.684,.713)+bed*vec3(.31,.29,.264),
			smoothstep(97.,331.,distance_m));
		rock=weathered_face(marble,p,slope.y,1.-relief,cloud,distance_m);
		rock*=.749+.406*relief+.187*smoothstep(.12,.344,face);
	}
	vec3 color=mix(meadow,rock,cliff);
	if(snowline>.001){
		vec3 ice=mix(texture(snow,pos*.113).rgb,texture(drifts,pos*.0231).rgb,.63);
		ice=mix(ice*vec3(.811,.856,.938),vec3(.511,.597,.697),.272);
		color=mix(color,ice,snowline);
	}
	vec2 litter_tilt=wood_floor(color,p,cover,grain,distance_m,1.-edge-snowline-cliff);
	color=under_canopy(color,cover,distance_m,p.y);
	float paved=.0;
	vec4 street=vec4(999.,999.,.0,.0);
	if(inhabited){
		int code=int(texture(settlements,(pos-vec2(4096.,-4096.))/vec2(10240.,3072.)).r*255.+.5)-1;
		if(code>=0&&code<8){
			vec2 site=(pos-squares[code])/512.+.5;
			vec2 town_offset=pos-squares[code];
			street=vec4((code==0||code==5)?town_offset.yx:town_offset,float(code),.0);
			vec3 marks=texture(villages,vec3(site,float(code))).rgb;
			vec3 walk=texture(paving,pos*.277).rgb*vec3(.881,.822,.773);
			paved=smoothstep(.23,.61,marks.r);
			color=mix(color,walk,paved);
			color=mix(color,dust,smoothstep(.11,.87,marks.g+.181*(grain-.5)));
			color=mix(color,meadow,smoothstep(.24,.71,marks.b));
		}
	}
	vec4 ink=texture(stripe,uv)*255.;
	float cross_m=(ink.r-128.)*.125;
	float span=abs(cross_m);
	float aa=clamp(.46*fwidth(cross_m),.011,.31);
	float road=.0;
	vec2 pavement_uv=pos*.191;
	if(ink.g>8.&&span<6.21){
		float access=smoothstep(71.,227.,ink.g);
		road=(1.-smoothstep(4.49-aa,4.55+aa,span+.079*(grain-.5)))*access;
		float shoulder=(1.-smoothstep(4.56,5.71,span+.346*(grain-.5)))*access;
		color=mix(color,dust*vec3(.816,.778,.77),shoulder);
		vec3 concrete=texture(asphalt,pavement_uv).rgb;
		float wheel=abs(abs(span-2.)-.783);
		vec3 tar=mix(concrete,vec3(dot(concrete,vec3(.273,.587,.14))),.731)*vec3(.586,.623,.686)*(.91+.186*cloud);
		tar*=.84+.16*smoothstep(.014,.43,wheel);
		float border=1.-smoothstep(.073-aa,.084+aa,abs(span-4.09));
		float dash=smoothstep(.089,.166,(ink.b-128.)/126.)*(1.-smoothstep(.058-aa,.077+aa,span));
		float paint=max(border,dash)*(.681+.273*grain)*(1.-smoothstep(103.,313.,distance_m));
		color=mix(color,mix(tar,vec3(.823,.794,.672),paint),road);
	}
	vec2 fw=fwidth(pos);
	if(distance_m<114. && abs(street.x)<131. && abs(street.y)<74.){
		color=high_street(color,street,grain,paved,span,road,distance_m,.39*max(fw.x,fw.y));
	}
	vec3 normal=slope;
	if(near_value>.002){
		vec2 soil=texture(normals_lawn,short_uv).xy-.5;
		soil+=litter_tilt*(1.-paved);
		if(cliff>.01)soil=mix(soil,texture(normals_cliff,pos*.164).xy-.5,cliff);
		if(road>.0)soil=mix(soil,texture(asphalt_n,pavement_uv).xy-.5,road);
		normal=normalize(normal+vec3(soil.x,.0,soil.y)*near_value*(.574-.314*road));
	}
	float wet=max(wetness,edge*.71);
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
	ALBEDO=max(color,vec3(.001))*shade.x*shade.y*atmosphere_shade(p)*(1.-wet*.251);
	ROUGHNESS=clamp(.919-.092*paved-.188*road-.319*wet,.27,.99);
	SPECULAR=.27+.293*wet;
}
