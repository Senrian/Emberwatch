shader_type spatial;
render_mode cull_disabled;
varying float edition;
varying vec2 page;
void vertex(){
	page=UV;
	edition=COLOR.r;
	float curl=sin(UV.x*3.14159);
	VERTEX.z+=.008*curl+.004*cos(UV.y*5.31);
	NORMAL=normalize(NORMAL+vec3(-.115*cos(UV.x*3.14159),.064*sin(UV.y*5.31),.0));
}
float box(vec2 p,vec2 c,vec2 size){
	vec2 e=abs(p-c)-size;
	return 1.-smoothstep(-.002,.002,max(e.x,e.y));
}
float hash21(vec2 p){
	return fract(sin(dot(p,vec2(78.734,17.283)))*9448.42);
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec2 uv=page;
	vec3 ink=vec3(.045,.061,.069);
	vec3 paper=vec3(.813,.751,.579);
	vec3 base=paper;
	float top=box(uv,vec2(.5,.095),vec2(.451,.066));
	float header=box(uv,vec2(.373,.095),vec2(.307,.046));
	base=mix(base,ink,top);
	base=mix(base,paper,header*.07);
	vec2 lattice=uv*vec2(39.,47.);
	float body=box(uv,vec2(.5,.553),vec2(.448,.369));
	float column=1.-step(.91,fract((uv.x-.051)*3.36));
	float stroke=step(.437,hash21(floor(lattice*vec2(2.41,1.))))*.51+.312;
	stroke*=1.-smoothstep(.551,.861,fract(lattice.y));
	float pixel=1.-smoothstep(.002,.032,max(fwidth(uv.x),fwidth(uv.y)));
	base=mix(base,ink,body*column*mix(.394,stroke,pixel));
	base=mix(base,ink,.87*box(uv,vec2(.5,.948),vec2(.453,.004)));
	base=mix(base,ink,box(uv,vec2(.491,.711),vec2(.451,.014)));
	if(edition>.43){
		base=mix(base,paper,box(uv,vec2(.337,.411),vec2(.29,.223)));
		float edge=box(uv,vec2(.337,.411),vec2(.278,.207));
		vec2 p=(uv-vec2(.06,.203))*vec2(1.8,2.416);
		vec3 plate=mix(vec3(.406,.337,.249),vec3(.693,.594,.423),p.y);
		plate=mix(plate,vec3(.872,.691,.392),1.-smoothstep(.127,.137,length(p-vec2(.69,.327))));
		float hill=.52+.098*sin(p.x*8.47)+.092*cos(p.x*4.63)+.017*sin(p.x*79.433);
		plate=mix(plate,ink*2.26,smoothstep(hill,hill+.016,p.y));
		plate=mix(plate,ink*1.56,smoothstep(hill+.143,hill+.164,p.y));
		plate=mix(plate,vec3(.251,.273,.227),smoothstep(.787,.792,p.y));
		float house=box(p,vec2(.292,.67),vec2(.204,.107));
		float roof=box(p,vec2(.292,.576),vec2(.247,.037));
		plate=mix(plate,ink,max(house,roof));
		float light=step(.329,fract(p.x*14.))*box(p,vec2(.305,.671),vec2(.171,.047));
		plate=mix(plate,paper,.697*light);
		base=mix(base,plate,edge);
	}else{
		base=mix(base,vec3(.253,.146,.073),box(uv,vec2(.498,.568),vec2(.42,.057)));
		base=mix(base,vec3(.603,.464,.256),box(uv,vec2(.303,.568),vec2(.148,.032)));
	}
	ALBEDO=base*(.979+.032*hash21(floor(uv*vec2(374.,571.))));
	ROUGHNESS=.863;
	BACKLIGHT=vec3(.156,.113,.082);
}
