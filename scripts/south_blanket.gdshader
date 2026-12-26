shader_type spatial;
render_mode cull_disabled;
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec2 p=UV*vec2(4.2,6.7);
	p.x+=floor(p.y)*.5;
	vec2 w=fract(p)-.5;
	float r=length(w);
	float fan=1.-smoothstep(.009,.029,abs(fract(r*8.3)-.5)*.13);
	fan*=smoothstep(.054,.147,r)*(1.-smoothstep(.47,.501,r));
	float band=1.-smoothstep(.009,.021,abs(UV.y-.898));
	band+=1.-smoothstep(.004,.014,abs(UV.y-.941));
	float thread=.95+.042*sin(UV.x*861.)*sin(UV.y*1103.);
	vec3 dye=mix(vec3(.029,.065,.103),vec3(.057,.109,.156),sin(UV.x*18.29)*.38+.55);
	ALBEDO=mix(dye,vec3(.841,.561,.278),clamp(fan*.219+band*.86,.0,1.))*thread;
	ROUGHNESS=.941;
	RIM=.13;
}
