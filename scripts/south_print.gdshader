shader_type spatial;
render_mode cull_disabled;
uniform float scene=1.;
float hash21(vec2 p){
	p=fract(p*vec2(.1011,.103));
	p+=dot(p,p.yx+29.714);
	return fract(p.x*p.y);
}
float noise1(float q) {
	float a=floor(q);
	float t=fract(q);
	return mix(hash21(vec2(a,1.)),hash21(vec2(a+1.,1.)),t*t*(3.-2.*t));
}
void fragment(){
	vec2 p=UV;
	float grain=hash21(floor(UV*vec2(591.,960.)));
	float edge=min(min(p.x,1.-p.x),min(p.y,1.-p.y));
	vec3 paper=mix(vec3(.89,.753,.522),vec3(.943,.821,.59),p.y);
	vec3 ink=scene>1.5?vec3(.13,.061,.034):vec3(.015,.094,.122);
	vec3 paint=paper;
	vec2 sun=(p-vec2(.696,.267))*vec2(.57,1.);
	paint=mix(vec3(.702,.061,.022),paint,smoothstep(.1,.104,length(sun)));
	for (int j=0;j<4;j++){
		float i=float(j);
		float u=p.x*4.+i*6.3+scene*.423;
		float silhouette=.516+i*.092;
		silhouette-=noise1(u)*.103+noise1(u*2.763)*.052+noise1(u*8.81)*.024+noise1(u*18.33)*.009;
		float detail=hash21(floor(vec2(u*68.,i)));
		if(j==3)silhouette-=.024*detail;
		float wash=mix(.092,.738,smoothstep(.0,4.,i));
		wash*=1.-.31*smoothstep(.024,.17,p.y-silhouette);
		paint=mix(paint,mix(paper,ink,wash),smoothstep(silhouette-.002,silhouette+.002,p.y));
	}
	float tide=step(.669,p.y)*(sin(p.y*214.+noise1(p.x*21.)*.372)*.024-.046);
	paint+=vec3(tide);
	// A small ferry and the reflections of her twin sails.
	vec2 boat=(p-vec2(.533,.794))*vec2(.8,1.);
	float hull=step(abs(boat.x),.136+boat.y*.68)*step(abs(boat.y),.009);
	float mast=step(abs(boat.x),.003)*step(abs(boat.y+.078),.089);
	float sail=step(-.154,boat.y)*step(boat.y,-.021)*step(abs(boat.x-.009),.076+boat.y*.486);
	paint=mix(paint,ink,clamp(hull+mast+sail,0.,1.));
	paint=mix(paper,paint,smoothstep(.018,.021,edge));
	paint*=.893+grain*.147;
	ALBEDO=paint;
	ROUGHNESS=.953;
	EMISSION=paint*.094;
}
