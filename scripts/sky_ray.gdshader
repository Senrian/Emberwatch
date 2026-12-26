shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float clock;
uniform vec3 rim: source_color;
varying vec3 coords;
void vertex(){
	coords=VERTEX;
	float x=abs(VERTEX.x);
	float flap=clock*1.46-x*.86-VERTEX.z*.41;
	float tail=smoothstep(1.53,7.14,VERTEX.z);
	VERTEX.y+=sin(flap)*.113*x*x + x*x*.025;
	VERTEX.y+=tail*.49*sin(flap*1.76);
	VERTEX.x+=tail*.87*cos(clock*1.89-VERTEX.z*.91);
	NORMAL=normalize(NORMAL+vec3(sign(VERTEX.x)*(.097*x*x*cos(flap)-.23*x*sin(flap)),0.,.046*x*x*cos(flap)));
}
void fragment(){
	vec2 p=vec2(abs(coords.x),coords.z);
	vec2 q=vec2(p.x*.8,p.y-p.x*.16);
	float ripple=sin(14.*length(q-vec2(.24,-1.44))-clock*1.7+sin(p.y*3.4));
	float thread=pow(.5+.5*ripple,7.);
	float border=1.-smoothstep(.008,.041,min(UV.y,1.-UV.y));
	float pattern=.5+.5*cos(p.y*6.+sin(p.x*5.-clock*.31));
	float spots=1.-smoothstep(.03,.1,length(fract(q*4.3)-.5));
	float edge=pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.4);
	float power=.075+border*.48+thread*(.08+.22*pattern)+edge*.33+spots*(.42+pattern)+smoothstep(2.9,4.25,p.x)*.41;
	ALBEDO=mix(vec3(.018,.057,.112),rim,pattern*.19+.29*thread);
	EMISSION=rim*power*1.37+vec3(.71,.39,.96)*thread*.18;
	ROUGHNESS=.43;
	SPECULAR=.46;
}
