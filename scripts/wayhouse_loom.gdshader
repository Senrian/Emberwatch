shader_type spatial;
render_mode cull_disabled, diffuse_burley;

float stripe(float u,float radius) {
	float f=abs(fract(u+.5)-.5);
	float a=max(.001,min(.25,fwidth(u))*.64);
	return 1.-smoothstep(radius-a,radius+a,f);
}

void fragment() {
	vec2 q=UV*vec2(6.1,8.4);
	vec3 red=vec3(.239,.032,.018);
	vec3 green=vec3(.013,.038,.043);
	vec3 ochre=vec3(.56,.287,.079);
	vec3 cream=vec3(.68,.57,.385);
	vec3 dark=vec3(.008,.009,.007);
	float t=.5+.5*cos((q.x+q.y)*136.);
	t=mix(t,.5,smoothstep(.004,.025,fwidth(q.x)+fwidth(q.y)));
	vec3 cx=mix(red,green,stripe(q.x,.233));
	vec3 cy=mix(red,green,stripe(q.y,.233));
	cx=mix(cx,dark,stripe(q.x,.123));
	cy=mix(cy,dark,stripe(q.y,.123));
	cx=mix(cx,ochre,stripe(q.x+.36,.024));
	cy=mix(cy,ochre,stripe(q.y+.36,.024));
	cx=mix(cx,cream,stripe(q.x,.019)*.82);
	cy=mix(cy,cream,stripe(q.y,.018)*.82);
	vec3 c=mix(cx,cy,.34+.32*t);
	if(UV.x<.028||UV.y<.014||UV.y>.98)c=green*.86;
	float wool=(sin(q.x*171.)*cos(q.y*211.))*.096;
	ALBEDO=c*(.927+wool+.063*t);
	ROUGHNESS=.965;
	if (!FRONT_FACING) NORMAL=-NORMAL;
	RIM=.24;
	RIM_TINT=.72;
}
