shader_type spatial;
render_mode cull_disabled;
varying vec3 bind;
varying vec3 pigment;
varying float phase;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
	bind=VERTEX;
	pigment=COLOR.rgb;
	phase=TIME*1.39;
	float tail=smoothstep(1.,25.,-bind.x);
	float wave=phase+bind.x*.132;
	float sweep=tail*tail*4.56;
	VERTEX.y+=sweep*sin(wave);
	VERTEX.x+=tail*tail*.62*sin(wave*2.);
	VERTEX.z+=tail*tail*1.38*cos(wave*.54);
	float fin=smoothstep(4.,13.,abs(bind.z))*(1.-tail);
	VERTEX.y+=sin(phase*.773-.13*abs(bind.z))*fin*2.4;
	NORMAL=normalize(NORMAL+vec3((.4*tail*sin(wave)-sweep*.126*cos(wave))*NORMAL.y,0.,-.27*sign(bind.z)*fin*NORMAL.y*sin(phase*.773-.13*abs(bind.z))));
}
void fragment(){
	vec2 uv=vec2(bind.x,bind.y+.31*abs(bind.z));
	vec2 map=vec2(uv.x,uv.y+.23*sin(uv.x*.53))*.34;
	float mottled=.45*cloud(map)+.29*cloud(3.77*map)+.26*cloud(18.52*map);
	float pore=cloud(uv*17.7);
	float vein=sin(bind.x*.21+bind.z*.52)+.66*cloud(.85*uv);
	float speck=pow(cloud(uv*2.93),9.);
	float spot=smoothstep(.7,.9,mottled+.33*speck);
	float upper=smoothstep(-.89,.73,bind.y);
	vec3 skin=pow(pigment,vec3(1.75))*(.47+mottled+.21*pore);
	ALBEDO=mix(skin,vec3(.61,.84,.89),upper*(spot*.54+.19*speck));
	ROUGHNESS=.42+.3*pore;
	SPECULAR=.38;
	float track=smoothstep(.2,.65,sin(bind.x*2.44))*(1.-smoothstep(.06,.32,abs(uv.y-.61*vein-1.35)));
	float pulse=.43+.49*smoothstep(-.1,.98,sin(phase-bind.x*.17));
	EMISSION=vec3(.16,.82,.96)*(upper*(.046+.17*spot+.46*speck)+track*1.32)*pulse;
}
