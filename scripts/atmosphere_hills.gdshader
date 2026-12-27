shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

#include "res://scripts/atmosphere_clouds.gdshaderinc"

uniform sampler2D coast: filter_linear, repeat_disable;
uniform sampler2D peaks: filter_linear, repeat_disable;
uniform sampler2D east_range: filter_linear, repeat_disable;
uniform sampler2D estuary_border: filter_linear, repeat_disable;
uniform sampler2D alpine_border: filter_linear, repeat_disable;
uniform bool alpine_loaded=false;
uniform sampler2D faces: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D powder: source_color, filter_linear_mipmap, repeat_enable;
uniform float stitching=.0;
uniform vec4 mountain_sun=vec4(.0);
varying float sunlit_ridge;
varying vec3 position_m;
varying vec3 hill_normal;
varying float ridge_height;
varying float ice_pocket;

float boundary(vec2 p) {
	return textureLod(coast,(p+4098.)/8196.,0.).r;
}

float estuary_height(vec2 at) {
	if(alpine_loaded)return textureLod(alpine_border,(at-vec2(4094.,-4098.))/vec2(10244.,3076.),.0).r;
	vec2 uv=(at+vec2(2.,1026.))/(vec2(textureSize(estuary_border,0))*4.);
	return 4.*textureLod(estuary_border,uv,.0).r;
}

float elevation(vec2 p) {
	float d=max(abs(p.x),abs(p.y))-4096.;
	if(p.x>4096.){
		if(p.y>=(alpine_loaded?-4096.:-1024.))return estuary_height(p);
		float height_m=textureLod(east_range,(p-vec2(4092.,-7172.))/vec2(10248.,6152.),.0).r;
		if(d<430.){
			height_m=mix(boundary(p),height_m,smoothstep(.0,430.,d));
			if(alpine_loaded)return height_m;
			float gap=-1024.-p.y;
			float west=smoothstep(.0,clamp(gap*.66,3.99,97.),p.x-4096.);
			height_m=mix(height_m,estuary_height(p),west*(1.-smoothstep(.0,288.,gap)));
		}
		return height_m;
	}
	float h=textureLod(peaks,(p+7176.)/vec2(14352.,10256.),.0).r;
	// The original survey ends exactly on the outermost 4 m column.
	if(d<430.) h=mix(boundary(p),h,smoothstep(0.,430.,d));
	return h;
}

#include "res://scripts/east29_crops_range.gdshaderinc"

// Distant snow can still see the sun when a valley floor is in shade.
// Cast a few short rays on this low-resolution grid only at low sun angles.
float alpenglow(vec2 at,float height) {
	if(mountain_sun.w<.002 || height<267.)return .0;
	float rim=smoothstep(4190.,4756.,max(abs(at.x),abs(at.y)));
	if(rim<.003)return .0;
	vec2 axis=normalize(mountain_sun.xz);
	float tangent=mountain_sun.y/max(.013,length(mountain_sun.xz));
	float rise=-.024;
	float dist=62.;
	for(int i=0;i<5;i++){
		vec2 sample_at=at+axis*dist;
		float shadow=(elevation(sample_at)-height-4.)/dist;
		rise=max(rise,shadow);
		dist=dist*1.934+48.;
	}
	float clearing=smoothstep(-.091,.048,tangent-rise);
	return clearing*rim*mountain_sun.w*smoothstep(267.,862.,height);
}

void vertex() {
	vec3 local=VERTEX;
	if(stitching>.0)local.z=.0;
	vec2 xz=(MODEL_MATRIX*vec4(local,1.)).xz;
	vec2 r=vec2(16.,.0);
	float h=elevation(xz);
	if(stitching>.0&&MODEL_MATRIX[3].x>4100.) {
		h=join_estuary(xz,VERTEX.z+.5);
		VERTEX.z=.0;
	}else if(stitching>.0) {
		// Join each 4 m edge to the straight line between adjacent ridge vertices.
		vec2 stride=MODEL_MATRIX[0].xz*stitching;
		float t=fract((VERTEX.x+4096.)/stitching);
		float outside=mix(boundary(xz-stride*t),boundary(xz+stride*(1.-t)),t);
		h=mix(boundary(xz),outside,VERTEX.z+.5);
		if(xz.x>4095.9 && xz.y>=-1024.)h=boundary(xz);
		VERTEX.z=0.;
	}
	vec4 adjacent=vec4(elevation(xz-r.xy),elevation(xz+r.xy),elevation(xz-r.yx),elevation(xz+r.yx));
	estuary_weight=.0;
	float outer=alpine_loaded?-5120.:-2048.;
	if(MODEL_MATRIX[3].x>4100.&&MODEL_MATRIX[3].z>=outer-2048.){
		estuary_weight=smoothstep(4096.,4310.,xz.x)*smoothstep(outer-2048.,outer-1059.,xz.y);
		if(stitching<=.0&&MODEL_MATRIX[3].z>outer)h=folded_backdrop(xz,h,adjacent);
	}
	VERTEX.y=h;
	position_m=vec3(xz.x,h,xz.y);
	hill_normal=normalize(vec3(adjacent.x-adjacent.y,32.,adjacent.z-adjacent.w));
	ice_pocket=clamp((dot(adjacent,vec4(.25))-h)*.086,-.91,1.);
	NORMAL=hill_normal;
	ridge_height=smoothstep(140.,900.,h);
	sunlit_ridge=alpenglow(xz,h);
}

void fragment() {
	vec2 coord=position_m.xz;
	// A single projection folds to a line where its UV plane is tangent
	// to a vertical ridge. Blend independent projections on the three axes.
	vec3 axes=pow(abs(hill_normal),vec3(3.82));
	axes/=max(.001,dot(axes,vec3(1.)));
	vec3 rough=axes.x*texture(faces,position_m.zy*vec2(.006,.0048)).rgb+
		axes.y*texture(faces,position_m.xz*.0046).rgb+
		axes.z*texture(faces,position_m.xy*vec2(.004,.008)).rgb;
	vec3 whitecap=axes.x*texture(powder,position_m.zy*.0024).rgb+
		axes.y*texture(powder,position_m.xz*.0029).rgb+
		axes.z*texture(powder,position_m.xy*.0025).rgb;
	vec3 snow=mix(vec3(.678,.731,.785),whitecap,.39);
	float ash=dot(rough,vec3(.18,.69,.13));
	float polar=max(smoothstep(129.,498.,position_m.y+144.*ash),smoothstep(1000.,1600.,-position_m.z));
	float angle=hill_normal.y+ash*.162;
	float ice=polar*smoothstep(.295,.742,angle-.063+.08*hill_normal.z+.258*ice_pocket+.31*(ash-.29));
	vec3 granite=mix(rough*vec3(.613,.735,.865),vec3(.079,.112,.145),.4);
	vec3 glacial=mix(snow*vec3(.613,.735,.898),vec3(.356,.435,.523),.3);
	// Windward ribs shed their snow. Accumulation thickens in sheltered
	// saddles. The ice line is shared by the dark rock and drift layers.
	float alpine=max(smoothstep(2550.,3590.,-coord.y),smoothstep(3088.,3390.,-coord.x)*(1.-smoothstep(1667.,2076.,coord.y)));
	if(alpine>.001){
		float relief=smoothstep(133.,454.,position_m.y);
		vec2 section=vec2(dot(coord,vec2(.281,.844)),position_m.y+.21*coord.x+.097*coord.y);
		vec3 flank=texture(faces,section*vec2(.0141,.0198)+rough.zy*.071).rgb;
		vec3 cut=texture(powder,section*vec2(.0161,.0097)+flank.xy*.094).rgb;
		float bed=dot(flank,vec3(.16,.77,.07));
		float scoured=smoothstep(.13,.43,bed);
		float shoulder=position_m.y+109.*ice_pocket+119.*(ash-.22)+63.*hill_normal.z;
		float crest=smoothstep(374.,662.,shoulder+94.*(scoured-.5));
		float field=smoothstep(.211,.71,hill_normal.y+.118*ice_pocket+.14*scoured+.163*crest);
		float frozen=crest*(.085+.915*field);
		ice=mix(ice,max(ice,frozen),alpine);
		float crack=abs(cut.g-.49*cut.r-.342*cut.b-.124);
		float seam=1.-smoothstep(.007,.066+min(.087,fwidth(crack)),crack);
		float face=.567+.31*scoured+.41*ash;
		vec3 shale=mix(granite,flank*vec3(.62,.69,.82),.38);
		granite=mix(granite,shale*face,relief*alpine);
		vec3 cap=mix(vec3(.268,.431,.593),vec3(.737,.821,.899),clamp(.36+bed+.36*cut.r+.153*ice_pocket,.0,1.));
		cap*=.94+.15*cut.b-.126*seam*(1.-field*.64);
		glacial=mix(glacial,cap,alpine*relief*.91);
	}
	vec3 meadow=vec3(.068,.117,.058)*(.61+ash);
	vec3 base=mix(meadow,granite,max(polar,smoothstep(.13,.47,1.-hill_normal.y)));
	vec3 stone=mix(base,glacial,ice*.94);
	// Cold northern faces keep their snow even on steep ridges.
	stone*=vec3(.79,.859,.932)+clamp(hill_normal.z,-.6,.6)*.13;
	stone*=mix(1.,.834,ridge_height)*(1.+alpine*ice*.31);
	if(estuary_weight>.001){
		vec3 exposed;
		vec3 crag=mountain_side(position_m,normalize(hill_normal),rough,ice_pocket,estuary_weight,exposed);
		stone=mix(stone,crag,estuary_weight);
		ice*=1.-estuary_weight*(1.-smoothstep(369.,631.,position_m.y));
		NORMAL=normalize(mat3(VIEW_MATRIX)*exposed);
	}
	float shade=atmosphere_shade(position_m);
	ALBEDO=stone*shade*clamp(.974-ice_pocket*.301,.53,1.18);
	ROUGHNESS=.945;
	float facing=smoothstep(-.026,.816,dot(normalize(hill_normal),mountain_sun.xyz));
	float clear=smoothstep(.284,.927,shade);
	float warmth=sunlit_ridge*facing*(.589+.411*clear);
	vec3 horizon=mix(vec3(1.,.268,.147),vec3(1.,.627,.334),smoothstep(.027,.197,mountain_sun.y));
	EMISSION=horizon*warmth*(.108+ice*.691)*(.681+.399*ash);
}
