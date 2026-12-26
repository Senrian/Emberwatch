shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/atmosphere_clouds.gdshaderinc"
uniform sampler2D basin: filter_linear, repeat_disable;
uniform vec4 grid;
uniform sampler2D shoal : filter_linear_mipmap, repeat_enable;
uniform sampler2D elevation: filter_linear, repeat_disable;
uniform sampler2D track: filter_linear, repeat_disable;
uniform sampler2D crags: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D drifts: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals_lawn: hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals_cliff: hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals_snow: hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shore_Diffuse: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D shore_nor_gl: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D shore_Rough: filter_linear_mipmap,repeat_enable;
uniform float frost=0.;
uniform float wetness=0.;
varying vec3 surface;
varying vec3 slope;
varying vec2 uv_world;
varying float horizon;
varying float enclosure;
uniform vec3 islands[3];
varying float lee;
float ht(vec2 p) {return textureLod(elevation,p,0.).r;}
float hash(vec2 p) {
	vec3 t=fract(p.xyx*vec3(.103,.121,.097));
	t+=dot(t,t.yzx+28.1);
	return fract((t.x+t.z)*t.y);
}
float noise(vec2 p) {
	vec2 i=floor(p);
	vec2 q=fract(p);
	q=q*q*(3.-2.*q);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),q.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),q.x),q.y);
}
void vertex(){
	vec2 xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	uv_world=(xz+3074.)/6148.;
	// Restrict the dune vegetation to surveyed islands. Fade over the
	// outer bank and keep the open strand and splash line exposed.
	lee=0.;
	for (int i=0;i<3;i++) {
		vec2 offset=xz-islands[i].xy;
		float r2=max(1.,islands[i].z*islands[i].z);
		lee=max(lee,1.-smoothstep(.38,.92,dot(offset,offset)/r2));
	}
	vec2 delta=vec2(1./1537.,0.);
	float h=ht(uv_world);
	slope=normalize(vec3(ht(uv_world-delta.xy)-ht(uv_world+delta.xy),8.,ht(uv_world-delta.yx)-ht(uv_world+delta.yx)));
	vec2 inner=(xz-grid.xy+.5)/grid.zw;
	if(all(greaterThan(inner,vec2(.0))) && all(lessThan(inner,vec2(1.)))){
		h=textureLod(basin,inner,0.).r;
		vec2 dx=vec2(1./grid.z,0.);
		vec2 dz=vec2(0.,1./grid.w);
		slope=normalize(vec3(textureLod(basin,inner-dx,0.).r-textureLod(basin,inner+dx,0.).r,2.,textureLod(basin,inner-dz,0.).r-textureLod(basin,inner+dz,0.).r));
	}
	VERTEX.y=h;
	surface=vec3(xz.x,h,xz.y);
	vec2 edge=delta*4.;
	float slopes=ht(uv_world+edge.xy)+ht(uv_world-edge.xy)+ht(uv_world+edge.yx)+ht(uv_world-edge.yx);
	enclosure=clamp((slopes-h*4.)*.025,-.11,.28);
	NORMAL=slope;
	TANGENT=normalize(cross(NORMAL,vec3(0.,0.,1.)));
	BINORMAL=normalize(cross(NORMAL,TANGENT));
	horizon=distance(surface,CAMERA_POSITION_WORLD);
}
void fragment(){
	vec2 coord=surface.xz;
	float n=noise(coord*.013)*.57+noise(coord*.039)*.28+noise(coord*.19)*.15;
	float steppe=smoothstep(-78.,20.,coord.x+360.+n*182.);
	float freckles=noise(coord*.47)*.6+noise(coord*.097)*.4;
	float crack=noise(coord*.025+vec2(1.7,4.2));
	float hillside=smoothstep(.119,.37,1.-slope.y+n*.081+freckles*.068);
	vec4 stream=vec4(0.,128.,-8.,128.);
	vec2 address=(coord-grid.xy+.5)/grid.zw;
	if(all(greaterThan(address,vec2(0.))) && all(lessThan(address,vec2(1.)))){
		stream=texture(basin,address);
	}
	float gravel=1.-smoothstep(.3,4.9,stream.g+freckles*1.8);
	float trail=1.-smoothstep(1.24,2.63,stream.a+.62*(freckles-.5));
	float alluvium=1.-smoothstep(3.,24.,stream.g);
	float mud=crack;
	float margin=surface.y-stream.b;
	if(alluvium>.001){
		mud=noise(coord*1.27+vec2(freckles,crack))*.65+noise(coord*3.64)*.35;
		hillside=clamp(hillside+alluvium*.44*smoothstep(.028,.201,1.-slope.y)*smoothstep(.25,.66,mud*.46+freckles*.54),0.,1.);
		gravel=1.-smoothstep(.24,4.44,stream.g+freckles*1.77+(mud-.5)*1.26);
	}
	float wet=gravel*(1.-smoothstep(-.08,.38,margin+.22*(mud-.5)+.19*(freckles-.5)));

	// East of the saddle the historic tree and snow lines stay unchanged.
	float alpine=smoothstep(1984.,2179.,-coord.x)*(1.-smoothstep(1760.,1992.,coord.y));
	vec2 lake=abs(coord-vec2(-2724.,1056.));
	float tarn=(1.-smoothstep(172.,195.,lake.x))*(1.-smoothstep(287.,318.,lake.y));
	float scree=tarn*(1.-smoothstep(72.39,75.38,surface.y+freckles*.832));
	float ledge=tarn*(1.-smoothstep(.016,.53,surface.y-72.+.21*(freckles-.5)));
	float snowline=smoothstep(127.,174.,surface.y+26.*n+14.*(freckles-.5)+frost*35.-alluvium*9.);
	float north=smoothstep(884.,1320.,-surface.z+154.*(n-.5));
	float highline=smoothstep(288.,369.,surface.y+39.*(n-.44)+22.*(freckles-.5)+44.*frost);
	float polar=mix(max(north,snowline),max(highline,smoothstep(1263.,1644.,-coord.y)),alpine);
	float ice=polar*smoothstep(.68,.924,slope.y+.12*n+.085*(freckles-.5))*(1.-.89*gravel);
	if(alpine>.001){
		// Protected snow pockets at the foot of the exposed headwalls.
		float shade=clamp(enclosure*2.12+.22*slope.z+.41*(freckles-.51),-.31,.68);
		float altitude=surface.y+shade*65.+34.*(n-.5)+frost*51.;
		float drift=smoothstep(276.,383.,altitude);
		float throat=1.-smoothstep(.164,.634,slope.y);
		float drift_cap=smoothstep(.137,.739,slope.y+shade*.594+.293*drift-.121*throat);
		ice=mix(ice,max(ice,drift*(.118+.882*drift_cap)),alpine);
	}
	float beach=1.-smoothstep(-5.,1.7,surface.y+1.7*n);
	float dune=lee*smoothstep(-6.93,-4.96,surface.y+2.1*(freckles-.32)+1.21*(n-.48));
	beach*=1.-.97*dune;
	float road_dist=texture(track,uv_world).r*63.75;
	float road=(1.-smoothstep(2.55,4.55,road_dist+.64*n))*(1.-smoothstep(70.,98.,-surface.y));
	float twin=1.-smoothstep(.11,.47,abs(road_dist-1.34+.142*(freckles-.5)));
	road*=1.-gravel;
	road=max(road,trail*.94);
	vec2 wide_uv=coord*.008+vec2(.061*n,.14);
	vec3 backdrop=texture(moss,wide_uv).rgb;
	float shift=noise(coord*.0044);
	vec3 golden=vec3(1.18,.80,.49);
	vec3 lush=vec3(.6,.97,.87);
	vec3 meadow=mix(golden,lush,clamp(.13+.76*steppe+.68*shift-.39*n,0.,1.));
	vec3 pasture=mix(vec3(.544,.928,.634),vec3(.99,.974,.523),smoothstep(.09,.81,shift*.57+freckles*.42));
	meadow=mix(meadow,pasture,alpine);
	vec2 lawn=coord*.272;
	vec3 turf=texture(grass,lawn).rgb;
	vec3 plant=mix(turf,backdrop,smoothstep(8.,142.,horizon)*.72)*meadow;
	plant*=.76+.35*n+.2*noise(coord*.27);
	plant*=vec3(.62,.74,.69);
	// Damp swards grade from yellow hillside to dark fern banks in the
	// forest. Keep the original grass field outside the watershed.
	float heath=smoothstep(.21,.71,.4*mud+.36*freckles+.24*noise(coord*.16+vec2(3.,1.)));
	plant*=mix(vec3(1.),mix(vec3(.53,.755,.693),vec3(.947,1.13,.874),heath),alluvium);
	vec3 stone_layer=vec3(0.);
	if(hillside>0. || gravel>0. || scree>0.) {
		vec3 w=pow(abs(slope),vec3(4.));
		w/=max(.001,w.x+w.y+w.z);
		vec3 c=texture(stone,surface.zy*.121).rgb*w.x+texture(stone,surface.xz*.121).rgb*w.y+texture(stone,surface.xy*.121).rgb*w.z;
		vec3 a=texture(crags,surface.zy*vec2(.017,.028)).rgb*w.x+texture(crags,surface.xz*.016).rgb*w.y+texture(crags,surface.xy*vec2(.017,.027)).rgb*w.z;
		float strata=sin(surface.y*1.27+coord.x*.17+coord.y*.31+6.2*n);
		stone_layer=mix(c,a,.19+.39*smoothstep(26.,216.,horizon))*(.74+.42*crack+.088*strata);
		if(alpine>.001){
			// Bedding crosses the face at metre scale. Local discontinuities
			// break the bedding plane where gullies cut through the limestone.
			float bed=surface.y*.118+coord.x*.033+coord.y*.016+1.41*n+.216*freckles;
			float gap=abs(fract(bed)-.5);
			float split=1.-smoothstep(.014,.063+min(.12,fwidth(bed)),gap);
			float ledges=.5+.5*cos(bed*1.237+4.2*crack);
			vec3 mineral=mix(vec3(1.02,1.09,1.22),vec3(1.73,1.56,1.42),ledges*.59+n*.41);
			// Broad rotated patches break up vertical repetitions even on a
			// continuous wall hundreds of metres high.
			vec3 warp=surface*.0037+(vec3(freckles,n,crack)-.5)*.039;
			vec2 patch=vec2(dot(warp,vec3(.677,.011,.745)),dot(warp,vec3(-.214,.937,.338)));
			vec3 large=texture(crags,patch).rgb;
			vec3 tone=mix(vec3(.48,.558,.69),vec3(.93,.941,.906),smoothstep(.15,.8,crack+.26*freckles));
			float luma=dot(a,vec3(.27,.54,.19));
			float exposed=smoothstep(.32,.72,slope.y);
			vec3 flank=mix(vec3(luma),a,exposed*.77+.11);
			vec3 limestone=(.216*c+.441*flank+.343*large)*mineral*tone;
			limestone*=.795+.432*freckles-.194*split;
			stone_layer=mix(stone_layer,limestone,alpine);
		}
	}
	vec3 color=mix(plant,stone_layer*vec3(.73,.81,.88),hillside);
	color=mix(color,texture(sand,coord*.19).rgb*1.32,beach);
	float tideline=(1.-smoothstep(-7.8,-3.75,surface.y+.77*freckles))*(1.-smoothstep(10.,22.,-surface.y));
	tideline*=1.-dune;
	float shingle=max(tideline*smoothstep(.09,.61,freckles+.32*crack-.181),gravel*.78);
	vec2 shingle_uv=coord*.46;
	if(alluvium>.0)shingle_uv+=vec2(.246*freckles,.181*crack);
	vec3 sediment=texture(dirt,coord*.23+vec2(0.,.06*n)).rgb;
	vec3 gravel_color=mix(stone_layer*vec3(.6,.68,.71),sediment*vec3(.67,.78,.88),.58);
	color=mix(color,gravel_color*(1.-.32*wet),gravel);
	if(shingle>.0)color=mix(color,texture(shore_Diffuse,shingle_uv).rgb*(.83-.27*wet),shingle);
	color*=1.-.23*tideline;
	if(scree>.0){
		vec3 washed=mix(stone_layer*vec3(.53,.61,.66),texture(shore_Diffuse,shingle_uv).rgb,.69);
		color=mix(color,washed*(1.-.28*ledge),scree);
		wet=max(wet,ledge);
		shingle=max(shingle,scree*.83);
	}
	// The wet margin is darkest just above the current wave, then
	// lightens rapidly underwater. Filter the moving light net with
	// distance so a distant bed cannot sparkle between pixels.
	if(gravel>.001 && horizon<61.){
		float line=margin+.082*(mud-.5)+.024*(n-.5);
		float wash=1.-smoothstep(.012,.153,abs(line-.046));
		float submerged=1.-smoothstep(-.117,.011,line);
		float strength=smoothstep(.12,.75,mud*.61+freckles*.39);
		color*=mix(vec3(1.),mix(vec3(.743,.82,.666),vec3(1.13,.974,.866),strength),gravel);
		color*=1.-.264*wash*gravel;
		if(submerged>.0){
			vec2 drift=coord+vec2(.137,.167)*surface.y;
			vec4 a=texture(shoal,drift*.397+vec2(-.032,.136)*TIME);
			vec4 b=texture(shoal,drift.yx*.523+vec2(.099,-.061)*TIME+a.rg*.137);
			float thread=abs(a.r-b.g*.68-a.a*.28);
			float band=1.-smoothstep(.003,.041+min(.076,fwidth(thread)),thread);
			float net=band*smoothstep(.24,.76,a.b*.48+b.a*.58);
			float light=submerged*gravel*(1.-smoothstep(8.,37.,horizon))*(1.-smoothstep(.43,2.33,-margin));
			color*=1.+light*(.43+1.43*net+.42*strength);
		}
	}
	vec3 clay=texture(dirt,coord*.14).rgb;
	color=mix(color,mix(clay,sediment,.18+freckles*.21)*(.84-.19*twin+.24*n)*(1.-.22*trail),road);
	vec2 warp=mat2(vec2(.9472,.32064),vec2(-.32064,.9472))*coord;
	vec3 windswept=mix(texture(snow,coord*.18).rgb,texture(drifts,warp*.008+vec2(.032*n)).rgb,smoothstep(9.,98.,horizon)*.91);
	color=mix(color,windswept*vec3(.72,.81,.91)*(.71+.32*n),ice*(1.-.41*road));
	color*=(1.-.51*(1.-smoothstep(-8.8,-5.8,surface.y)))*(1.-enclosure);
	color*=1.-.074*noise(coord*.049)-.133*(1.-smoothstep(.08,.6,freckles));
	float shade=atmosphere_shade(surface);
	float damp=max(wet,wetness*(1.-ice));
	float puddle=damp*road*smoothstep(.978,.999,slope.y)*smoothstep(.47,.73,noise(coord*1.1)*.46+noise(coord*.26)*.54+.18*twin);
	ALBEDO=color*shade*(1.-.24*damp-.24*puddle);
	ROUGHNESS=mix(mix(.88,.57,beach*.67+ice*.27)-.26*damp,.13,puddle);
	if(shingle>.0)ROUGHNESS=mix(ROUGHNESS,.21+.56*texture(shore_Rough,shingle_uv).r-.11*wet,shingle);
	if(gravel>.0)ROUGHNESS=mix(ROUGHNESS,.205+.11*mud,wet*(1.-smoothstep(.12,.64,abs(margin))));
	SPECULAR=.22+.16*damp+.24*puddle+.15*shingle;
	if(horizon<115.) {
		vec3 normal_mix=mix(texture(normals_lawn,lawn).rgb,texture(normals_cliff,coord*.13).rgb,max(hillside,max(road*.59,gravel)));
		if(shingle>.0)normal_mix=mix(normal_mix,texture(shore_nor_gl,shingle_uv).rgb,shingle);
		NORMAL_MAP=mix(normal_mix,texture(normals_snow,coord*.18).rgb,ice);
		NORMAL_MAP_DEPTH=(1.-smoothstep(30.,114.,horizon))*.8*(1.-.92*puddle);
	}
}
