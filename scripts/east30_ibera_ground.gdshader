shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/atmosphere_clouds.gdshaderinc"
#include "res://scripts/east30_paving.gdshaderinc"
#include "res://scripts/east29_crops_geology.gdshaderinc"
uniform sampler2D elevation:filter_linear,repeat_disable;
uniform sampler2D stripe:filter_linear,repeat_disable;
uniform sampler2D channels:filter_linear,repeat_disable;
uniform sampler2D trails:hint_default_black,filter_linear_mipmap,repeat_disable;
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D woodshade:hint_default_white,filter_linear_mipmap,repeat_disable;
uniform sampler2D settlements:filter_nearest,repeat_disable;
uniform sampler2DArray villages:filter_linear_mipmap,repeat_disable;
uniform vec2 squares[5];
uniform bool inhabited=false;
uniform sampler2D grass:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D crags:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sand:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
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
const vec2 DOMAIN=vec2(4100.,3076.);
const vec2 ORIGIN=vec2(-4098.,4094.);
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
	float woodland=1.-cover.r;
	float cliff=smoothstep(.121,.437,steep+rough+.083*(relief-.5)-.118*woodland);
	float high=smoothstep(81.,251.,p.y);
	float near_value=1.-smoothstep(42.,278.,distance_m);
	vec2 short_uv=mat2(vec2(.826,.563),vec2(-.563,.826))*pos*.219;
	vec3 ground=texture(grass,short_uv).rgb;
	vec3 grassland=texture(moss,pos*.0541+vec2(.351,.19)).rgb;
	vec3 dust=texture(dirt,pos*.259).rgb;
	vec3 soil=mix(ground,grassland,.53+.291*(1.-near_value));
	float humid=smoothstep(.133,.691,cloud+.347*woodland-.159*high-.121*slope.z-.123*relief);
	float shade_grass=smoothstep(.11,.773,grain+.369*humid);
	vec3 hay=mix(vec3(.178,.186,.071),vec3(.281,.267,.099),grain);
	vec3 meadow=soil*mix(vec3(.937,1.046,.691),vec3(.383,.798,.419),humid);
	meadow=mix(meadow,hay,.079+.107*(1.-humid));
	meadow*=.746+.418*shade_grass;
	float chalk=smoothstep(.56,.893,cloud+.21*grain+.27*high);
	meadow=mix(meadow,dust*vec3(.886,.857,.798),.193*chalk*(1.-woodland));
	vec3 rock=meadow;
	vec3 fractures=vec3(.0);
	if(cliff>.001){
		// The scale of the fractures follows the outcrop, independently
		// of the fine stone pores. Rain drains down folds in the rock.
		vec3 axis=pow(abs(slope),vec3(4.));
		axis/=max(.001,dot(axis,vec3(1.)));
		vec2 plane=vec2(dot(pos,vec2(.713,-.701)),p.y+.236*p.x-.171*p.z);
		vec2 warp=vec2(.417*cloud+.049*grain,.29*cloud+.071*relief);
		vec3 granular=texture(stone,p.zy*.073).rgb*axis.x+
			texture(stone,p.xz*.13).rgb*axis.y+texture(stone,p.xy*.089).rgb*axis.z;
		vec2 ux=vec2(p.z+.139*p.y,p.y-.153*p.z)*.0109+warp*.197;
		vec2 uz=vec2(p.x-.171*p.y,p.y+.274*p.x)*.0127+warp*.23;
		vec3 ridge=texture(crags,plane*.0191+warp*.107).rgb;
		vec3 bed=texture(stone,ux).rgb*axis.x+ridge*axis.y+texture(stone,uz).rgb*axis.z;
		vec3 raw=mix(granular,bed,.377+.319*smoothstep(49.,316.,distance_m));
		raw=mix(raw,ridge,.21);
		float stone_luma=dot(raw,vec3(.251,.613,.136));
		float downwash=field_noise((pos+vec2(.093,.12)*p.y)*.142);
		float drip=smoothstep(.437,.856,downwash+.193*grain-.27*relief);
		float pocket=field_noise(plane*.044+.14*cloud);
		float salt=1.-smoothstep(5.,87.,p.y);
		float iron=smoothstep(.51,.917,.68*pocket+.31*grain+.23*salt-.179*woodland);
		vec3 limestone=mix(vec3(.693,.743,.79),vec3(1.09,1.041,.913),cloud);
		vec3 hearth=mix(vec3(1.07,.823,.652),vec3(1.467,.977,.617),salt);
		rock=mix(vec3(stone_luma),raw,.237)*mix(limestone,hearth,iron);
		rock*=.669+.443*relief+.186*grain-.253*drip;
		float lichen=smoothstep(.529,.863,slope.y-.267*relief+.241*humid+.294*woodland);
		rock=mix(rock,meadow*vec3(.649,.754,.681),.743*lichen);
		if(distance_m<674.){
			vec2 zx=texture(normals_cliff,ux).xy-.5;
			vec2 xz=texture(normals_cliff,uz).xy-.5;
			fractures=vec3(.0,zx.y,zx.x)*axis.x+vec3(xz,.0)*axis.z;
			fractures*=cliff*(1.-smoothstep(267.,674.,distance_m))*.827;
		}
	}
	vec3 color=mix(meadow,rock,cliff);
	vec2 soil_patch=abs(pos-vec2(-1984.,4936.));
	float garden=smoothstep(-9.,5.,max(soil_patch.x-241.,soil_patch.y-223.));
	vec2 litter_tilt=wood_floor(color,p,cover,grain,distance_m,garden-cliff);
	color=under_canopy(color,cover,distance_m,p.y);
	float shore=texture(channels,uv).r*255.;
	float bank=1.-smoothstep(124.,149.,shore+17.*(grain-.5));
	float spray=1.-smoothstep(-7.9,-5.7,p.y+.87*grain-.381);
	float edge=max(spray,bank*.54);
	float beach_wet=.0;
	float strand=(1.-smoothstep(-6.3,1.71,p.y+2.41*(cloud-.51)+1.3*(grain-.5)))*(1.-cliff);
	if(strand>.001||bank>.001){
		vec3 shingle=texture(gravel,pos*.283).rgb;
		vec3 golden=texture(sand,short_uv*.537).rgb*vec3(1.09,.977,.824);
		vec3 pebbles=mix(dust*vec3(.834,.741,.593),shingle*.66,.317+.41*grain);
		vec3 beach=mix(pebbles,golden,strand*(.681+.351*cloud));
		color=mix(color,beach,max(strand,bank*(.831+.13*grain)*(1.-cliff)));
		if(distance_m<147.){
			float tide_h=p.y+8.+.231*(shingle.g-.217)+.131*(grain-.5);
			float swash=sin(TIME*1.36+pos.x*.64+pos.y*.397)*.049;
			float fringe=1.-smoothstep(-.19,.69,tide_h+swash);
			float soaked=1.-smoothstep(128.,132.,shore+6.*(grain-.5)+shingle.r);
			beach_wet=max(fringe,.71*soaked)*(1.-smoothstep(58.,147.,distance_m));
			vec3 wrack=shingle*vec3(.379,.501,.243);
			float algae=smoothstep(.369,.697,.317*shingle.r+.39*grain+.43*cloud);
			color=mix(color,wrack,algae*beach_wet*.69);
			color*=1.-.163*beach_wet;
		}
	}
	float paved=.0;
	vec4 street=vec4(999.,999.,.0,.0);
	if(inhabited){
		int code=int(texture(settlements,(pos-vec2(-4096.,4096.))/vec2(4096.,3072.)).r*255.+.5)-1;
		if(code>=0&&code<5){
			vec2 site=(pos-squares[code])/512.+.5;
			vec2 town_offset=pos-squares[code];
			street=vec4((code==1||code==4)?town_offset.yx:town_offset,float(code),1.);
			vec3 marks=texture(villages,vec3(site,float(code))).rgb;
			vec3 walk=texture(paving,pos*.277).rgb*vec3(.881,.822,.773);
			paved=smoothstep(.23,.61,marks.r);
			color=mix(color,walk,paved);
			color=mix(color,dust,smoothstep(.11,.87,marks.g+.181*(grain-.5)));
			color=mix(color,meadow,smoothstep(.24,.71,marks.b));
		}
	}
	if(distance_m<659.){
		vec2 index=(pos.y<5700.?pos-vec2(-2176.,4416.):pos-vec2(-3696.,5568.))*2.;
		if(all(greaterThanEqual(index,vec2(0.)))&&all(lessThan(index,vec2(640.,1152.)))){
			float foot=texture(trails,index/vec2(896.,1856.)).r;
			float track=smoothstep(.517,.81,foot+.193*(grain-.5)+.101*(ground.g-.5));
			vec3 chalk_dust=mix(dust*vec3(1.17,1.049,.849),texture(gravel,pos*.391).rgb,.139);
			color=mix(color,chalk_dust,track*(1.-smoothstep(346.,659.,distance_m)));
		}
		if(pos.x> -2176.&&pos.x< -1728.&&pos.y>4768.&&pos.y<5120.){
			vec2 rows=((pos-vec2(-2176.,4768.))*2.+vec2(.0,1152.))/vec2(896.,1856.);
			float bed=texture(trails,rows).r;
			float edge_mix=smoothstep(.116,.39,bed+.076*(grain-.5));
			vec3 floor_color=dust*mix(vec3(1.077,.87,.659),vec3(.418,.394,.224),bed);
			color=mix(color,floor_color,.863*edge_mix);
		}
	}
	vec4 ink=texture(stripe,uv)*255.;
	if(pos.x< -3590.&&pos.x> -3695.&&abs(pos.y-6080.)<46.){
		vec2 chamber=pos-vec2(-3631.,6078.);
		float hollow=1.-smoothstep(11.,16.,length(chamber*vec2(.49,1.))+.826*grain);
		float daylight=1.-smoothstep(3.51,6.6,length(chamber)+.47*cloud+.46*grain);
		vec2 tide_uv=(pos-vec2(-3696.,6016.))*2.+vec2(640.,.0);
		float line=texture(trails,tide_uv/vec2(896.,1856.)).r;
		float stain=smoothstep(.09,.79,line+.077*(grain-.5));
		vec3 chips=texture(gravel,pos*.746).rgb;
		vec3 damp=mix(color*vec3(.791,.743,.636),dust*vec3(.827,.691,.531),.217);
		color=mix(color,damp,hollow*(1.-daylight));
		color=mix(color,chips*vec3(.479,.419,.313),stain*.537);
		color*=1.+.191*daylight-.167*stain;
		beach_wet=max(beach_wet,.89*stain);
	}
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
	vec3 normal=normalize(slope+fractures);
	if(near_value>.002){
		vec2 surface_tilt=texture(normals_lawn,short_uv).xy-.5;
		surface_tilt+=litter_tilt*(1.-paved);
		if(cliff>.01)surface_tilt=mix(surface_tilt,texture(normals_cliff,pos*.164).xy-.5,cliff);
		if(road>.0)surface_tilt=mix(surface_tilt,texture(asphalt_n,pavement_uv).xy-.5,road);
		normal=normalize(normal+vec3(surface_tilt.x,.0,surface_tilt.y)*near_value*(.574-.314*road));
	}
	float wet=max(wetness,edge*.71);
	wet=max(wet,beach_wet*(1.-max(road,paved)));
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
	ALBEDO=max(color,vec3(.001))*shade.x*shade.y*atmosphere_shade(p)*(1.-wet*.251);
	ROUGHNESS=clamp(.919-.092*paved-.188*road-.319*wet-.289*beach_wet,.23,.99);
	SPECULAR=.27+.293*wet+.103*beach_wet;
}
