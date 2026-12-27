shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D snow: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D drifts: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D marks: hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 climate=vec3(.0);
uniform float tree_range=93.;
uniform bool pack_ice=false;

varying vec3 p;
varying vec3 n;

vec3 potential(vec2 key){
	vec3 a=fract(key.xyx*vec3(.1193,.1249,.1631));
	a+=dot(a,a.yxz+39.7);
	return fract((a.xxy+a.yzz)*a.zyx);
}

// A frozen gas plume leaves a stack of lenticular rings. The same
// bed produces several layers, visible at different refraction offsets.
float gas_cell(vec2 q,float scale,float z,float footprint) {
	vec2 ix=floor(q/scale);
	vec3 pick=potential(ix+21.41*z);
	vec2 shift=(pick.xy-.5)*.53;
	vec2 local=fract(q/scale)-.5-shift;
	float radius=.069+pick.z*.225;
	float d=length(local*vec2(1.+.27*pick.x,.91+pick.y*.11));
	float aa=clamp(footprint*.64/scale,.013,.48);
	float cap=1.-smoothstep(radius-aa,radius+aa,d);
	float lip=smoothstep(radius*.48-aa,radius*.87,d);
	return cap*(.56+.31*lip+.11*pick.y);
}
float plume(vec2 q,vec2 parallax,float footprint) {
	vec2 grid=q/5.3;
	vec2 seed=floor(grid);
	vec3 where=potential(seed);
	vec3 cluster=potential(seed+vec2(31.89,8.13));
	vec2 ray=5.3*(fract(grid)-.5-(where.xy-.5)*.55);
	float theta=cluster.x*6.2831;
	ray=mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)))*ray;
	vec2 bank=ray*vec2(.94+.26*cluster.x,1.+1.23*cluster.y);
	float span=.29+.64*cluster.z;
	float mask=1.-smoothstep(span*.37,span,length(bank));
	vec2 satellite=bank+vec2(.468,.28);
	mask=max(mask,.73*(1.-smoothstep(.091,.371,length(satellite))));
	float abundance=smoothstep(.29,.71,where.z);
	float value=.0;
	if(mask*abundance>.002){
		vec2 bottom=ray+parallax*.57+seed*2.1;
		vec2 mid=ray+parallax*.247+seed*1.9;
		vec2 top=ray+parallax*.051+seed;
		value=.42*gas_cell(bottom,.387,7.,footprint);
		value+=.67*gas_cell(mid,.216,3.,footprint);
		value+=.86*gas_cell(top,.122,13.,footprint);
		value+=.29*gas_cell(top*1.4,.061,15.,footprint);
	}
	return clamp(value*mask*abundance,.0,1.);
}

void vertex(){
	p=VERTEX;
	n=NORMAL;
}

void fragment(){
	vec3 eye=(INV_VIEW_MATRIX*vec4(VIEW,.0)).xyz;
	vec2 q=p.xz;
	float d=length(VERTEX);
	float nev=clamp(dot(eye,n),.0,1.);
	float rim=pow(1.-nev,4.);
	vec2 lean=-eye.xz*.716*inversesqrt(1.-dot(eye.xz,eye.xz)*.52);
	vec2 drift=texture(marks,q*.043).xy-.5;
	float macro=texture(drifts,q*.0094+.015*drift).r;
	float grain=texture(snow,q*.18).r;
	vec2 detail=texture(marks,q*.27-.016*drift).xy-.5;
	vec3 slate=vec3(.007,.041,.073);
	vec3 ice=vec3(.033,.187,.223);
	vec3 mist=vec3(.281,.429,.51);
	vec3 ivory=vec3(.72,.83,.92);
	vec3 normal=n;
	if(pack_ice){
		vec2 facet=vec2(p.x+p.z*.72,p.y+.43*p.z);
		float scars=texture(snow,facet*.82+detail*.01).r;
		float face=clamp(UV.x*.54+smoothstep(.49,.89,UV.y)*.39,.0,.92);
		float dust=clamp(face*(.47+.78*scars)+.28*climate.z,.0,1.);
		vec3 body=mix(slate,ice,.45+.43*COLOR.r);
		body=mix(body,mist,.52*COLOR.g+.42*UV.y);
		ALBEDO=mix(body,ivory*(.53+.59*grain),dust)*(.61+.39*UV.y);
		ROUGHNESS=.115+.42*dust+.18*scars;
		SPECULAR=.62;
		BACKLIGHT=body*.51;
		normal=normalize(n+.23*vec3(detail.x,detail.y,drift.y));
	}else{
		float blur=max(length(dFdx(q)),length(dFdy(q)));
		float near=1.-smoothstep(16.,mix(24.,44.,smoothstep(62.,92.,tree_range)),d);
		float air=.0;
		if(near>.001){
			air=plume(q+.341*drift+.047*detail,lean,blur)*near;
		}
		vec2 bed=q+lean*.77+.31*drift;
		float streaks=texture(drifts,bed*vec2(.019,.076)).r;
		float skin=texture(snow,q*vec2(.67,.183)+.023*drift).r;
		float smoke=smoothstep(.17,.83,macro+.21*drift.y);
		float bloom=smoothstep(.253,.99,streaks+.17*macro);
		float edge=1.-smoothstep(.4,9.7,UV.x+drift.x*3.1+1.38*(grain-.6));
		float frost=clamp(edge+.27*climate.z+.071*smoothstep(.6,.88,grain),.0,1.);
		float flecks=smoothstep(.73,.89,skin+.32*detail.x);
		float dust=smoothstep(.86,1.,smoke*.42+grain*.31+skin*.42);
		vec3 base=mix(slate,ice,smoke*smoke*.92);
		base=mix(base,mist,clamp(.047+.43*bloom+.12*rim,.0,.77));
		base=mix(base,ivory,clamp(.079*flecks+.192*dust+.774*air,.0,.97));
		vec3 powder=mix(grain,macro,smoothstep(11.,91.,d)*.85)*ivory*.86;
		ALBEDO=mix(base,powder,frost);
		ROUGHNESS=mix(.096+.081*skin+.142*dust,.69,frost);
		SPECULAR=mix(.54,.19,frost);
		METALLIC=.024;
		RIM=.033*(1.-frost);
		RIM_TINT=.46;
		vec2 slope=drift*.067+detail*(.063+.61*frost+.29*dust);
		normal=normalize(vec3(slope.x,1.,slope.y));
	}
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
}
