shader_type spatial;
render_mode cull_disabled;
uniform sampler2D elevation : filter_linear,repeat_disable;
uniform sampler2D basin : filter_linear,repeat_disable;
float hatch(float s,float r){
	float f=fwidth(s);
	return (1.-smoothstep(r,r+f*.94,abs(fract(s)-.5)))*(1.-smoothstep(.42,.96,f));
}
void fragment(){
	vec2 paper=UV;
	vec2 anchor=vec2(.623,.487);
	vec2 p=(paper-anchor)*vec2(1470.,1030.)+vec2(-1368.,104.);
	vec2 local=(p+vec2(1792.5,256.5))/vec2(1025.,769.);
	float h=texture(elevation,(p+vec2(3074.))/6148.).r;
	vec4 valley=texture(basin,local);
	float low=min(min(local.x,local.y),min(1.-local.x,1.-local.y));
	float hill=mix(h,valley.r,smoothstep(.0,.035,low));
	float coast=1.-smoothstep(-8.5,-7.2,hill);
	float stream=step(.0,low)*(1.-smoothstep(.0,2.,valley.g));
	float grid=.143*(hatch(paper.x*8.+.5,.006)+hatch(paper.y*6.+.5,.006));
	float ink=hatch(hill*.035,.011)*.314+hatch(hill*.016,.012)*.187;
	float shadow=.179*clamp(dFdx(hill)-dFdy(hill),-.87,1.);
	vec3 base=vec3(.71,.546,.31);
	vec3 green=vec3(.373,.412,.198);
	vec3 ocean=vec3(.119,.258,.303);
	vec3 land=mix(base,green,smoothstep(.0,173.,hill)*.7);
	land=mix(land,ocean,max(stream,coast)*.879);
	land*=1.-grid-ink-shadow;
	vec2 inset=abs(paper-.5);
	float corner=max(inset.x,inset.y);
	land=mix(land,base,smoothstep(.455,.459,corner));
	land*=1.-(1.-smoothstep(.001,.006,abs(corner-.464)))*.69;
	vec2 delta_j=(paper-anchor)*vec2(1.438,1.);
	float point=1.-smoothstep(.013,.018,length(delta_j));
	point+=1.-smoothstep(.003,.007,abs(length(delta_j)-.039));
	vec2 rel=delta_j;
	float heading=atan(rel.y,rel.x);
	float sector=step(abs(abs(heading)-3.14159),.694);
	float beam=hatch(length(rel)*6.,.002)*sector;
	land=mix(land,vec3(.37,.039,.016),clamp(point+beam*.45,.0,1.));
	ALBEDO=land;
	ROUGHNESS=.88;
}
