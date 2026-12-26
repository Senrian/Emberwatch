shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float edge=min(UV.x,1.-UV.x);
	float seam=1.-smoothstep(.001,.004,abs(edge-.021));
	float wave=.5+.5*sin(178.*UV.x+11.17*UV.y);
	float grain=.5+.5*sin(977.*UV.x)*sin(1017.*UV.y);
	vec3 flax=vec3(.58,.462,.315);
	vec3 ink=vec3(.164,.058,.033);
	vec3 color=flax;
	float wear=.056*sin(66.*UV.x+14.*UV.y)+.023*wave;
	if(UV2.x<.5) {
		float stripe=min(abs(edge-.068),abs(edge-.084));
		stripe=min(stripe,min(abs(UV.y-.618),abs(UV.y-.634)));
		color=mix(flax,ink,.89*(1.-smoothstep(.003,.006,stripe)));
		float pocket=max(abs(UV.x-.5)-.193,abs(UV.y-.832)-.079);
		color*=.87+.13*smoothstep(-.003,.0,pocket);
		seam=max(seam,1.-smoothstep(.001,.005,abs(pocket)));
	} else if (UV2.x<1.5) {
		color=mix(flax,ink,.857);
	} else {
		color=vec3(.71,.632,.501);
		if(UV.y<1.79) color*=.824;
	}
	ALBEDO=color*(.813+grain*.151+wear)+seam*.057;
	ROUGHNESS=.864;
	SPECULAR=.211;
	RIM=.119;
}
