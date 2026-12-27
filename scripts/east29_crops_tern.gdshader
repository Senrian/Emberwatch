shader_type spatial;
render_mode cull_disabled,diffuse_burley;
void vertex(){
	if(COLOR.a>.593){
		float arm=abs(VERTEX.x);
		float side=sign(VERTEX.x);
		float phase=INSTANCE_CUSTOM.x;
		float stroke=INSTANCE_CUSTOM.y;
		float hinge=.11+.69*stroke*sin(phase);
		float carpus=-.05+.816*stroke*sin(phase-.39);
		float hand=-.16+.99*stroke*sin(phase-.83);
		vec3 chain=vec3(hinge,carpus,hand);
		vec3 length_m=clamp(arm-vec3(.032,.172,.28),vec3(.0),vec3(.14,.108,.261));
		VERTEX.y+=dot(sin(chain),length_m);
		VERTEX.x=side*(min(arm,.032)+dot(cos(chain),length_m));
		VERTEX.z+=.043*smoothstep(.24,.51,arm)*stroke*cos(phase-.51);
		float part=mix(hinge,carpus,smoothstep(.11,.211,arm));
		part=mix(part,hand,smoothstep(.26,.31,arm));
		NORMAL=normalize(NORMAL+vec3(-side*sin(part),cos(part)-1.,.0));
	}
}
void fragment(){
	if(dot(NORMAL,VIEW)<.0)NORMAL=-NORMAL;
	float grain=cos(UV.x*179.86+sin(UV.y*7.86)*.39);
	float detail=1.-smoothstep(.011,.11,fwidth(UV.x));
	vec3 tint=COLOR.rgb*(.933+.052*detail*grain);
	ALBEDO=tint;
	ROUGHNESS=.74;
	SPECULAR=.22;
	BACKLIGHT=tint*(COLOR.a>.592?.26:.09);
}
