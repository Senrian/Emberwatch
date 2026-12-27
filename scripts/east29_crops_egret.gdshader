shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
float plume(vec2 p){
	vec3 h=fract(vec3(p.xyx)*vec3(.231,.459,.192));
	h+=dot(h,h.yzx+23.7);
	return fract(h.x*(h.z+h.y));
}
void fragment(){
	if(dot(NORMAL,VIEW)<.0)NORMAL=-NORMAL;
	float part=UV2.x;
	float rough=.79;
	float spec=.26;
	float tip=abs(UV.x-.5);
	vec3 tint=COLOR.rgb;
	if(part<1.5||part>5.5){
		vec2 v=UV*(part>.5&&part<1.5?vec2(9.,19.):vec2(28.,26.));
		float fine=1.-smoothstep(.041,.54,length(fwidth(v)));
		float h=fract(v.y+sin(v.x*2.937)*.133+tip*.61);
		float pinion=smoothstep(.86,1.,h);
		float w=plume(floor(v));
		float fiber=plume(floor(vec2(v.x*6.+sin(4.*v.y),v.y*2.)));
		float depth=clamp(.73*tint.b+.063+.84*UV.y,.0,1.);
		vec3 base=mix(vec3(.422,.479,.534),vec3(.911,.896,.816),depth);
		tint=base*(1.+fine*(.18*(fiber-.5)+.14*(w-.5)-.1*pinion));
		if(part>.5&&part<1.5){
			tint*=.97-.14*tip;
			tint+=vec3(.101,.083,.047)*(1.-smoothstep(.0,.021+fwidth(UV.x),tip));
		}
		BACKLIGHT=tint*.16;
	}else if(part<2.5){
		tint=vec3(.956,.438,.059)*(.683+.311*UV.y);
		rough=.46;
	}else if(part<3.5){
		rough=.207;
		spec=.49;
	}else if(part<4.5){
		tint=vec3(.028,.032,.023)*(.86+.135*cos(UV.y*93.49));
	}else{
		EMISSION=tint*.28;
	}
	ALBEDO=tint;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
