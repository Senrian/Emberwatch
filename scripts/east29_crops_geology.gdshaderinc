// The second channel stores signed profile curvature measured from the
// unmodified survey. Broad convex shoulders dry faster. The concave fans
// carry washed clay and evergreen understory farther up the slope.
uniform sampler2D organic:hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
float rock_exposure(float channel){
	return (channel>.003 && channel<.997)?channel:.5;
}
vec3 fieldstone(vec3 base,vec3 coarse,vec3 grass,float face,float curved,
				float cloud,float grain,float sea,float dist){
	float mineral=smoothstep(.307,.704,cloud*.79+.13*grain+.143*curved);
	float fade=smoothstep(21.,349.,dist);
	vec3 rock=mix(base,coarse,.28+fade*.41);
	float value=dot(rock,vec3(.268,.601,.131));
	vec3 gneiss=mix(vec3(.581,.641,.679),vec3(.823,.792,.691),mineral);
	vec3 basalt=mix(vec3(.417,.506,.529),vec3(.879,.724,.617),mineral);
	vec3 matrix=mix(gneiss,basalt,sea);
	rock=(rock*.341+vec3(value)*.659)*matrix;
	rock*=.697+.423*curved+.21*grain;
	float moss=smoothstep(.296,.86,face*.78+.39*(1.-curved)+.31*(.48-cloud));
	vec3 mossy=grass*vec3(.604,.734,.657);
	return mix(rock,mossy,.72*moss);
}
vec3 under_canopy(vec3 surface_color,vec2 survey,float dist,float high){
	float curve=rock_exposure(survey.g);
	float cover=1.-survey.r;
	float hill=smoothstep(4.5,37.,high);
	float contrast=(curve-.5)*hill;
	vec3 ambient=vec3(.573,.674,.682);
	vec3 sheltered=mix(ambient,vec3(.747,.847,.793),smoothstep(65.,515.,dist));
	surface_color*=mix(vec3(1.),sheltered,cover);
	surface_color*=vec3(1.)+contrast*vec3(.404,.267,.211);
	return surface_color;
}

// The soil texture encodes fresh and decayed tissue, fibers and fine
// branches. Its pair of gradients replaces baked-in sunlight, so even
// flat needles catch a moving torch. Only sample on shaded, unpaved soil.
vec2 wood_floor(inout vec3 base,vec3 place,vec2 shelter,float grain,float dist,float wild){
	float load=smoothstep(.24,.77,1.-shelter.r+.181*(grain-.51));
	load*=clamp(wild,.0,1.)*smoothstep(.53,4.91,place.y)*(1.-smoothstep(34.,104.,dist));
	vec2 rotation=vec2(.911,.412);
	vec2 ground_uv=mat2(rotation,vec2(-rotation.y,rotation.x))*place.xz*.2604167;
	vec2 delta=vec2(grain,shelter.g)*vec2(.101,.139);
	vec2 sample_at=ground_uv+delta;
	if(load<.002)return vec2(.0);
	vec4 litter=texture(organic,sample_at);
	if(litter.a+litter.b+litter.r<.001)return vec2(.0);
	float moisture=1.-smoothstep(.13,.81,shelter.g+.373*(grain-.5));
	float bark=smoothstep(.26,.74,litter.g);
	float oak=1.-smoothstep(-96.,71.,place.x);
	float fern=smoothstep(2991.,3918.,place.z)*(1.-oak);
	vec3 duff=mix(vec3(.087,.059,.031),vec3(.044,.071,.022),moisture);
	vec3 fresh=mix(vec3(.212,.116,.046),vec3(.17,.142,.033),fern);
	fresh=mix(fresh,vec3(.236,.159,.068),oak);
	vec3 bedding=mix(duff,fresh,bark)*(.219+1.86*litter.r);
	float texture_gain=1.+load*.731*(litter.r-.453);
	base=mix(base*texture_gain,bedding,load*(.441+.347*bark));
	vec2 tilt=(litter.ba-.5)*load;
	return vec2(dot(tilt,rotation),dot(tilt,vec2(-rotation.y,rotation.x)));
}

// A succession of harder bands breaks through weathered softer strata.
// The same plane cuts across the fitted ledge and the exposed survey.
// Screen-space filtering keeps the narrow veins still on a long lens.
vec3 weathered_face(vec3 color,vec3 p,float upward,float moisture,float relief,float dist){
	float shoulder=smoothstep(.011,.379,1.-upward);
	float exposure=shoulder*smoothstep(15.,127.,dist)*(1.-smoothstep(1291.,2351.,dist));
	float cross_bed=p.y+.139*p.x-.081*p.z+1.019*relief;
	float strata=cross_bed*.41+.29*sin(.107*p.x+.223*p.z)+.419*sin(.097*p.y);
	float fault=abs(fract(strata*.317)-.5)*2.;
	float width=min(.27,fwidth(strata)*.17);
	float ledge=1.-smoothstep(.0,.151+width,fault);
	float streak=.381*sin(strata)+.247*cos(strata*1.91+relief*.93);
	float varnish=smoothstep(.17,.91,moisture+.28*relief+.29*streak);
	float pores=.721-.196*ledge+.383*varnish+.117*streak;
	vec3 rock=color*mix(vec3(.897,.924,.883),vec3(.831,.847,.924),varnish);
	vec3 soil=mix(rock,vec3(.079,.106,.067),.34*moisture*ledge);
	return mix(color,soil*pores,exposure*.86);
}
