shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
uniform vec3 dark : source_color=vec3(.376,.133,.126);
uniform vec3 shade : source_color=vec3(.11,.042,.071);
uniform vec3 woven : source_color=vec3(.913,.604,.306);
uniform bool carpet=false;
void fragment(){
	vec2 p=UV*vec2(8.,6.);
	float aa=min(.12,1.2*max(fwidth(p.x),fwidth(p.y)));
	vec2 tile=abs(fract(p)-.5);
	float lozenge=tile.x+tile.y;
	float fibre=.043*sin(337.*UV.x)+.025*cos(420.*UV.y);
	float star=1.-smoothstep(.0,.032+aa,abs(lozenge-.295));
	float petals=1.-smoothstep(.013,.086+aa,abs((tile.x*tile.y)-.043));
	float rim=min(.5-abs(UV.x-.5),.5-abs(UV.y-.5));
	vec3 thread=mix(dark,shade,.54*smoothstep(.21,.71,lozenge));
	float accent=.22*star+.108*petals;
	if(carpet){
		float band=1.-smoothstep(.0,.008+aa*.075,min(abs(rim-.053),abs(rim-.097)));
		accent+=.731*band+.194*star;
	}else accent*=.423;
	ALBEDO=mix(thread,woven,min(.92,accent))*(.982+fibre);
	ROUGHNESS=.928;
}
