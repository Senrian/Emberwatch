// On the eastern side, the extra posts at the 4 m boundary meet the
// less dense shared ridge grids, even when fast rendering is enabled.
uniform float sky_interval=16.;
varying float estuary_weight;

float align_extra_post(vec2 at,vec2 direction){
	float offset=fract(dot(at,direction)/sky_interval);
	vec2 start=at-direction*(sky_interval*offset);
	return mix(elevation(start),elevation(start+direction*sky_interval),offset);
}

float join_estuary(vec2 at,float side){
	float step_m=sky_interval*.5;
	float offset=fract(at.x/step_m);
	vec2 start=at-vec2(step_m*offset,.0);
	float edge=mix(estuary_height(start),estuary_height(start+vec2(step_m,.0)),offset);
	return mix(estuary_height(at),edge,side);
}

float folded_backdrop(vec2 at,float height_m,vec4 side_heights){
	if(at.x<=4096.01)return align_extra_post(at,vec2(.0,1.));
	float outer=alpine_loaded?-5120.:-2048.;
	if(at.y<=outer+.01)return align_extra_post(at,vec2(1.,.0));
	float strength=smoothstep(4096.,4144.,at.x)*smoothstep(outer,outer+48.,at.y)*smoothstep(-outer-1024.,-outer-977.,-at.y);
	strength*=smoothstep(4.,96.,height_m);
	if(strength<.001)return height_m;
	// Small ribs follow existing stone texture on the nearest skyline.
	vec2 strata_uv=mat2(vec2(.832,.554),vec2(-.554,.832))*at*.00413;
	float vein=textureLod(faces,strata_uv,3.6).r-textureLod(faces,strata_uv,6.1).r;
	float fold=smoothstep(5.,62.,length(side_heights.xz-side_heights.yw));
	float outcrop=clamp(vein*14.,-1.,1.)*(1.671+4.31*fold);
	return height_m+strength*outcrop;
}

vec3 mountain_side(vec3 p,vec3 normal,vec3 grain,float hollow,float weight,out vec3 n){
	vec2 section=vec2(dot(p.xz,vec2(.817,-.537)),p.y+.214*p.x+.117*p.z);
	vec2 uv=section*vec2(.0087,.0153)+grain.rg*.061;
	vec3 flank=texture(faces,uv).rgb;
	vec3 vein=texture(faces,p.xz*.013+flank.zy*.114).rgb;
	float drainage=smoothstep(-.41,.83,hollow+grain.g-.19);
	float steep=1.-normal.y;
	float gully=smoothstep(.106,.627,grain.g+.48*flank.g+.107*hollow);
	float rock=smoothstep(.13,.417,steep+.141*flank.r-.073*drainage);
	float contour=sin(p.y*.394+dot(p.xz,vec2(.047,.061))+5.6*vein.g);
	float fine=1.-smoothstep(.014,.17,abs(dFdx(uv.x))+abs(dFdy(uv.y)));
	vec3 basalt=mix(vec3(.083,.086,.093),vec3(.233,.214,.164),gully);
	basalt*=.571+.69*flank.g+.773*grain.r+.061*fine*contour;
	vec3 thicket=mix(vec3(.054,.079,.042),vec3(.141,.186,.079),gully);
	thicket*=.576+.989*vein.g+.64*grain.g;
	float rise=alpine_loaded?218.:.0;
	float barren=smoothstep(241.+rise,513.+rise,p.y+62.*hollow+51.*normal.z);
	vec3 bank=mix(thicket,basalt,max(rock,.827*barren));
	float drift=smoothstep(428.+rise,703.+rise,p.y+66.*normal.z+119.*hollow+99.*(grain.r-.187));
	drift*=smoothstep(.19,.81,normal.y+.21*drainage+.16*flank.r);
	vec3 snow=vec3(.383,.464,.564)*(.783+.263*vein.g+.417*grain.g);
	vec3 outcrop=mix(bank,snow,drift);
	float highlight=.871+.147*gully+.154*normal.z;
	float shade=1.-.233*drainage*(1.-drift);
	n=normalize(normal+vec3(flank.r-vein.g,.0,grain.r-flank.g)*(.78*rock+.19)*weight);
	return outcrop*highlight*shade;
}
