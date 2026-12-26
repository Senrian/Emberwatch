shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

#include "res://scripts/atmosphere_clouds.gdshaderinc"

uniform sampler2D coast: filter_linear, repeat_disable;
uniform sampler2D peaks: filter_linear, repeat_disable;
uniform sampler2D faces: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D powder: source_color, filter_linear_mipmap, repeat_enable;
uniform float stitching=.0;
uniform vec4 mountain_sun=vec4(.0);
varying float sunlit_ridge;
varying vec3 position_m;
varying vec3 hill_normal;
varying float ridge_height;

float boundary(vec2 p) {
	return textureLod(coast,(p+3074.)/6148.,0.).r;
}

float elevation(vec2 p) {
	float d=max(abs(p.x),abs(p.y))-3072.;
	float h=textureLod(peaks,(p+7176.)/vec2(14352.,10256.),.0).r;
	// The original survey ends exactly on the outermost 4 m column.
	if(d<430.) h=mix(boundary(p),h,smoothstep(0.,430.,d));
	return h;
}

// Distant snow can still see the sun when a valley floor is in shade.
// Cast a few short rays on this low-resolution grid only at low sun angles.
float alpenglow(vec2 at,float height) {
	if(mountain_sun.w<.002 || height<267.)return .0;
	float rim=smoothstep(3181.,3732.,max(abs(at.x),abs(at.y)));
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
	if(stitching>.0) {
		// Join each 4 m edge to the straight line between adjacent ridge vertices.
		vec2 stride=MODEL_MATRIX[0].xz*stitching;
		float t=fract((VERTEX.x+3072.)/stitching);
		float outside=mix(boundary(xz-stride*t),boundary(xz+stride*(1.-t)),t);
		h=mix(boundary(xz),outside,VERTEX.z+.5);
		VERTEX.z=0.;
	}
	VERTEX.y=h;
	position_m=vec3(xz.x,h,xz.y);
	hill_normal=normalize(vec3(elevation(xz-r.xy)-elevation(xz+r.xy),32.,elevation(xz-r.yx)-elevation(xz+r.yx)));
	NORMAL=hill_normal;
	ridge_height=smoothstep(140.,900.,h);
	sunlit_ridge=alpenglow(xz,h);
}

void fragment() {
	vec2 coord=position_m.xz;
	vec2 triplane=coord*.0023+position_m.y*vec2(.0021,.0012);
	vec3 rough=texture(faces,triplane).rgb;
	vec3 snow=texture(powder,coord*.0034+position_m.y*.0011).rgb;
	float ash=dot(rough,vec3(.18,.69,.13));
	float polar=max(smoothstep(129.,498.,position_m.y+144.*ash),smoothstep(1000.,1600.,-position_m.z));
	float angle=hill_normal.y+ash*.162;
	float ice=polar*smoothstep(.51,.89,angle-.063+.08*hill_normal.z);
	vec3 granite=mix(rough*vec3(.613,.735,.865),vec3(.079,.112,.145),.4);
	vec3 glacial=mix(snow*vec3(.613,.735,.898),vec3(.356,.435,.523),.3);
	vec3 meadow=vec3(.068,.117,.058)*(.61+ash);
	vec3 base=mix(meadow,granite,max(polar,smoothstep(.13,.47,1.-hill_normal.y)));
	vec3 stone=mix(base,glacial,ice*.94);
	// Cold northern faces keep their snow even on steep ridges.
	stone*=vec3(.79,.859,.932)+clamp(hill_normal.z,-.6,.6)*.13;
	stone*=mix(1.,.834,ridge_height);
	float shade=atmosphere_shade(position_m);
	ALBEDO=stone*shade;
	ROUGHNESS=.945;
	float facing=smoothstep(-.026,.816,dot(normalize(hill_normal),mountain_sun.xyz));
	float clear=smoothstep(.284,.927,shade);
	float warmth=sunlit_ridge*facing*(.589+.411*clear);
	vec3 horizon=mix(vec3(1.,.268,.147),vec3(1.,.627,.334),smoothstep(.027,.197,mountain_sun.y));
	EMISSION=horizon*warmth*(.108+ice*.691)*(.681+.399*ash);
}
