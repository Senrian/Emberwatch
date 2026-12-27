shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/atmosphere_clouds.gdshaderinc"
#include "res://scripts/east29_crops_geology.gdshaderinc"

uniform sampler2D elevation:filter_linear,repeat_disable;
uniform sampler2D woodshade:hint_default_white,filter_linear_mipmap,repeat_disable;
uniform sampler2D track:filter_linear,repeat_disable;
uniform sampler2D roads:filter_linear,repeat_disable;
uniform sampler2D settlements:filter_nearest,repeat_disable;
uniform sampler2DArray villages:filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec2 squares[26];
uniform bool inhabited=false;
uniform sampler2D district:hint_default_black,filter_linear_mipmap,repeat_disable;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D crags:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D dirt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sand:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D shore_Diffuse:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D shore_nor_gl:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normals_lawn:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normals_cliff:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt_n:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving_n:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 sunward=vec3(.4,.75,.4);
uniform float wetness=0.;
varying vec3 surface;
varying vec3 slope;
varying float enclosure;
varying float ridge;
varying float horizon;
float ht(vec2 p){return textureLod(elevation,p,0.).r*4.;}
float noise(vec2 p) {
	vec2 i=floor(p), q=fract(p);
	q=q*q*(3.-2.*q);
	return mix(mix(atmosphere_hash(i),atmosphere_hash(i+vec2(1.,0.)),q.x),
		mix(atmosphere_hash(i+vec2(0.,1.)),atmosphere_hash(i+1.),q.x),q.y);
}
void vertex(){
	vec2 xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	vec2 uv=(xz+vec2(2.,1026.))/vec2(14340.,8196.);
	vec2 dx=vec2(1./3585.,0.),dz=vec2(0.,1./2049.);
	float h=ht(uv);
	vec4 band=vec4(ht(uv-dx),ht(uv+dx),ht(uv-dz),ht(uv+dz));
	slope=normalize(vec3(band.x-band.y,8.,band.z-band.w));
	float relief=1.-smoothstep(58.,148.,distance(xz,CAMERA_POSITION_WORLD.xz));
	if(relief>0. && h>4.8){
		vec2 w=fract(xz*.25);
		vec2 curvature=vec2(band.x+band.y,band.z+band.w)-2.*h;
		float bend=-.5*dot(w*(1.-w),curvature);
		float gravel=noise(xz*.34)*.066+noise(xz*1.124)*.042-.054;
		float exposed=(1.-smoothstep(.981,.999,slope.y))*(1.-step(.12,textureLod(roads,uv,0.).g));
		float seam=smoothstep(0.,.023,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
		h+=(clamp(bend,-.11,.11)+gravel)*exposed*relief*seam;
	}
	float envelope=ht(uv+dx*4.)+ht(uv-dx*4.)+ht(uv+dz*4.)+ht(uv-dz*4.);
	enclosure=clamp((envelope-h*4.)*.03,-.13,.31);
	ridge=1.;
	if(sunward.y>.01 && sunward.y<.8 && h>9.){
		float probe=-1., stride=14.;
		for(int i=0;i<6;i++){
			float diff=ht(uv+sunward.xz*stride/vec2(14340.,8196.))-h-sunward.y*stride;
			probe=max(probe,(diff-1.)/stride);
			stride*=2.17;
		}
		ridge=1.-smoothstep(-.04,.11,probe)*smoothstep(9.,49.,h);
	}
	VERTEX.y=h;
	surface=vec3(xz.x,h,xz.y);
	horizon=distance(surface,CAMERA_POSITION_WORLD);
	NORMAL=slope;
	TANGENT=normalize(cross(slope,vec3(0.,0.,1.)));
	BINORMAL=normalize(cross(slope,TANGENT));
}
float paint(float a,float half_w,float aa) {
	return 1.-smoothstep(half_w-aa,half_w+aa,abs(a));
}
float repeat_stripe(float t,float spacing,float half_w,float aa){
	return paint(mod(t+.5*spacing,spacing)-.5*spacing,half_w,aa);
}
void fragment(){
	vec2 p=surface.xz;
	float h=surface.y;
	vec2 uv=(p+vec2(2.,1026.))/vec2(14340.,8196.);
	float n=noise(p*.009)*.54+noise(p*.031)*.3+noise(p*.117)*.16;
	float grain=noise(p*.581)*.48+noise(p*.097)*.52;
	vec2 woodland=texture(woodshade,uv).rg;
	float curve=rock_exposure(woodland.g);
	float cliff=smoothstep(.079,.327,1.-slope.y+(n-.5)*.181+(curve-.5)*.076);
	float beach=(1.-smoothstep(-4.,.4,h+1.4*(n-.5)))*(1.-cliff);
	float rocks=beach*smoothstep(.43,.66,n+.19*(grain-.5));
	vec2 slant=vec2(p.x*.8-p.y*.6,p.x*.6+p.y*.8);
	vec2 lawn=mix(p,slant,.19)*.18+vec2(.32*n,.21*grain);
	vec3 paint_lawn=texture(grass,lawn).rgb;
	vec3 soil=texture(dirt,slant*.127).rgb;
	vec3 grassland=mix(paint_lawn,texture(moss,slant*.024).rgb,.225+.34*smoothstep(12.,118.,h));
	grassland*=mix(vec3(.45,1.06,.77),vec3(.83,1.14,.72),smoothstep(.28,.8,n));
	grassland*=.854+.28*grain;
	vec3 color=mix(grassland,soil*.92,smoothstep(.69,.88,n+.11*grain)*.78);
	if(cliff>.0){
		vec3 wt=pow(abs(slope),vec3(5.));
		wt/=dot(wt,vec3(1.));
		vec2 band=vec2(1.37*n+.277*curve+.197*grain,h*.073+noise(p*.007)*.76+.39*curve);
		vec3 stonework=texture(stone,surface.zy*.067+band*.261).rgb*wt.x+
			texture(stone,surface.xy*.067-band*.178).rgb*wt.z+
			texture(crags,slant*.047+band*.149).rgb*wt.y;
		vec2 seam=vec2(slant.x+slant.y*.261,.73*h+slant.y*.31)*.0143;
		vec3 outcrop=texture(crags,seam+band*.149).rgb;
		float coast=smoothstep(2890.,3700.,p.y);
		vec3 bed=fieldstone(stonework,outcrop,grassland,slope.y,curve,n,grain,coast,horizon);
		bed=weathered_face(bed,surface,slope.y,1.-curve,n,horizon);
		color=mix(color,bed,cliff);
	}
	if(beach>.0){
		vec3 strand=texture(sand,p*.229).rgb*vec3(1.03,1.,.94);
		color=mix(color,strand,beach);
		color=mix(color,texture(shore_Diffuse,p*.117).rgb,rocks);
		color*=mix(.47,1.,smoothstep(-8.4,-6.,h));
	}
	// Municipal streets use exact metre coordinates so the zebra crossings,
	// stop lines and signal heads line up at all 169 intersections.
	vec4 ink=texture(roads,uv)*255.;
	vec2 local=p-vec2(7008.,1440.);
	vec2 ij=clamp(round(local/vec2(112.,96.)),vec2(-6.),vec2(6.));
	vec2 cell=local-ij*vec2(112.,96.);
	vec2 off=abs(cell);
	vec2 main_road=vec2(1.)-step(vec2(.5),mod(abs(ij),vec2(3.)));
	vec2 width=vec2(4.)+main_road*3.;
	vec2 kerb=off-width;
	float aa=clamp(max(fwidth(p.x),fwidth(p.y))*.43,.009,.33);
	float fine=1.-smoothstep(55.,232.,horizon);
	bool city=abs(local.x)<689. && abs(local.y)<593.;
	float tarmac=0.,walk=0.,yellow=0.,white=0.,brake=0.,red=0.,rubber=0.,warning=0.;
	float sandwalk=0.,clay=0.,court=0.;
	if(inhabited && !city){
		int village=int(texture(settlements,(p+vec2(.0,1024.))/vec2(14336.,8192.)).r*255.+.5)-1;
		if(village>=0 && village<26){
			vec2 village_uv=(p-squares[village])/512.+.5;
			vec3 mark=texture(villages,vec3(village_uv,float(village))).rgb;
			float edge=smoothstep(.0,.018,min(min(village_uv.x,1.-village_uv.x),min(village_uv.y,1.-village_uv.y)));
			walk=smoothstep(.23,.61,mark.r)*edge;
			sandwalk=smoothstep(.11,.87,mark.g+(.18*grain-.09))*edge;
			court=smoothstep(.24,.71,mark.b)*edge;
		}
	}
	// The loading strip extends past the last 512 m paint tile.
	if(p.x>8871. && p.x<8910. && abs(p.y-2368.)<192.){
		walk=max(walk,1.-smoothstep(189.,192.,abs(p.y-2368.)));
	}
	if(city){
		float edge=min(kerb.x,kerb.y);
		float town_edge=min(680.-abs(local.x),584.-abs(local.y));
		vec3 zone=texture(district,(p-vec2(6240.,800.))/vec2(1536.,1280.)).rgb;
		tarmac=(1.-smoothstep(-aa,.045+aa,edge))*smoothstep(-.4,.0,town_edge);
		float curb=1.-smoothstep(2.93,3.03,edge);
		walk=max(zone.r,curb*smoothstep(-2.8,-2.68,town_edge));
		sandwalk=zone.g;
		court=zone.b;
		if(fine>.0){
			bool ns=kerb.x<kerb.y;
			float cross_m=ns?off.x:off.y;
			float run=ns?cell.y:cell.x;
			float u=ns?kerb.y:kerb.x;
			float w=ns?width.x:width.y;
			float multi=ns?main_road.x:main_road.y;
			// Tactile ribs are continuous until the level pedestrian ramp.
			warning=paint(edge-1.48,.176,aa)*step(3.05,u);
			float crossing=paint(u-3.16,1.95,aa)*step(cross_m,w-.32)*step(.5,main_road.x+main_road.y);
			white=crossing*repeat_stripe(cross_m,.82,.225,aa);
			float past=mix(1.04,5.84,step(.5,main_road.x+main_road.y));
			float open_arm=step(past,u);
			float stop_side=step(.0,cell.x*cell.y*(ns?1.:-1.));
			brake=paint(u-past,.156,aa)*step(cross_m,w-.28)*stop_side;
			white=max(white,brake);
			white=max(white,paint(cross_m-w+.22,.068,aa)*open_arm);
			white=max(white,paint(cross_m-3.5,.071,aa)*multi*open_arm*max(step(u,17.),step(7.5,mod(run,12.))));
			yellow=paint(cross_m-.127*multi,.069,aa)*open_arm*max(multi,step(7.5,mod(run,12.)));
			if(main_road.x+main_road.y>1.5 && max(off.x,off.y)<6.74){
				float yellow_box=max(repeat_stripe(cell.x+cell.y,3.26,.069,aa),repeat_stripe(cell.x-cell.y,3.26,.069,aa));
				yellow=max(yellow,max(yellow_box,paint(max(off.x,off.y)-6.62,.091,aa)))*.79;
			}
			rubber=paint(abs(mod(cross_m,3.5)-1.75)-.82,.296,aa);
		}
	}
	// A 4 m signed distance field with a unit-circle phase. It remains
	// sub-pixel accurate even where the road runs diagonally across a tile.
	if(ink.g>39. && length(ink.zw-128.)>48. && (!city || abs(local.x)>678.8 || abs(local.y)>582.8)){
		float side=(ink.x-128.)*.125;
		float range_m=texture(track,uv).r*63.75;
		float r=max(abs(side),range_m-1.49);
		float kind=clamp(round((ink.y-64.)/48.),0.,3.);
		float w=kind<.5?5.:(kind<1.5?3.2:(kind<2.5?5.2:7.));
		float axis=kind>1.5 && kind<2.5?3.52:w;
		float ramp=smoothstep(.07,.31,length(ink.zw/255.-.5));
		float shoulder=1.-smoothstep(w+.18,w+1.78+(n-.5),r);
		clay=shoulder*smoothstep(58.,63.,ink.y);
		tarmac=max(tarmac,(1.-smoothstep(w-.032-aa,w+.046+aa,r))*smoothstep(58.,63.,ink.y));
		red=step(axis+.094,r)*step(r,w-.18)*step(1.51,kind)*step(kind,2.49);
		if(fine>.0){
			float pair=kind<1.5?.0:.123;
			yellow=max(yellow,paint(r-pair,.069,aa)*ramp*max(step(1.5,kind),step(.617,(ink.z-128.)/126.)));
			white=max(white,max(paint(r-w+.23,.078,aa),paint(r-axis+.09,.07,aa))*ramp);
			if(kind>2.5)white=max(white,paint(r-3.5,.069,aa)*step(.31,(ink.z-128.)/126.)*ramp);
			rubber=paint(abs(mod(r,3.5)-1.75)-.82,.31,aa);
		}
	}
	color=mix(color,soil,sandwalk*.81+clay*.19);
	vec2 pave_uv=p*.183;
	float pavement=max(walk,court);
	if(pavement>.001){
		vec3 brick=texture(paving,pave_uv).rgb;
		color=mix(color,brick*mix(vec3(1.04,1.02,.98),vec3(.72,.76,.81),n),pavement);
		color=mix(color,vec3(.525,.303,.037)*(.9+.16*sin((p.x+p.y)*85.)),warning*walk*.77*fine);
		color=mix(color,brick*vec3(.43,.783,.664),court);
	}
	vec2 tar_uv=p*.141;
	float road_wear=smoothstep(.13,.76,noise(p*.74)*.56+.44*grain);
	if(tarmac>.001){
		vec3 tar=texture(asphalt,tar_uv).rgb;
		tar=mix(vec3(dot(tar,vec3(.24,.64,.12))),tar,.11)*.62+vec3(.023,.029,.036);
		tar*=.88+.213*grain-.149*rubber*fine+.09*noise(slant*.013);
		tar=mix(tar,vec3(.31,.056,.032)*(.71+tar.r+.41*road_wear),red);
		float paint_loss=fine*(.58+.32*road_wear);
		tar=mix(tar,vec3(.73,.728,.653),white*paint_loss);
		tar=mix(tar,vec3(.75,.475,.043),yellow*paint_loss);
		color=mix(color,tar,tarmac);
	}
	float wet=max(wetness,1.-smoothstep(-7.8,-6.27,h));
	float smooth_patch=wet*smoothstep(.976,.999,slope.y)*smoothstep(.49,.743,.49*grain+.51*noise(p*.264));
	float film=smooth_patch*max(tarmac,.73*walk);
	color*=1.-enclosure;
	vec2 litter_tilt=wood_floor(color,surface,woodland,grain,horizon,city?.0:1.-max(max(tarmac,clay),max(pavement,sandwalk))-cliff-beach);
	color=under_canopy(color,woodland,horizon,h);
	color*=mix(vec3(.42,.557,.71),vec3(1.),ridge);
	color*=1.-.245*wet-.23*film;
	color=mix(color,color*vec3(.8,.888,1.08)+vec3(.006,.01,.017),smoothstep(80.,1150.,horizon)*.65);
	ALBEDO=max(color,vec3(.001))*atmosphere_shade(surface);
	ROUGHNESS=mix(.87-.088*tarmac-.196*wet-.11*beach,.119,film);
	SPECULAR=.217+.135*wet+.243*film;
	if(horizon<146.){
		vec3 norm=mix(texture(normals_lawn,lawn).rgb,texture(normals_cliff,slant*.092).rgb,cliff);
		if(rocks>.0)norm=mix(norm,texture(shore_nor_gl,p*.117).rgb,rocks);
		if(pavement>.0)norm=mix(norm,texture(paving_n,pave_uv).rgb,pavement);
		if(tarmac>.0)norm=mix(norm,texture(asphalt_n,tar_uv).rgb,tarmac);
		norm.xy+=vec2(.476,-.476)*litter_tilt;
		NORMAL_MAP=norm;
		NORMAL_MAP_DEPTH=(1.-smoothstep(27.,146.,horizon))*(.94-.26*tarmac)*(1.-.91*film);
	}
}
