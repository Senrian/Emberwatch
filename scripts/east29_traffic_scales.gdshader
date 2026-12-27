shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;

uniform vec4 dorsum:source_color;
uniform vec4 flank:source_color;
uniform vec4 belly:source_color;
uniform vec4 fins:source_color;
uniform int pattern;
uniform float length_m;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx)*vec3(.17312,.13485,.13787));
	p3 += dot(p3, p3.yzx+13.7);
	return fract((p3.x+p3.y)*p3.z);
}
void vertex() {
	float s=clamp(.5+VERTEX.z/length_m,.0,1.);
	float w=smoothstep(.23,.91,s);
	float phase=6.*s-17.3*TIME;
	float k=.066+.064*pow(.5+.5*cos(6.6*TIME),3.);
	VERTEX.x+=sin(phase)*k*w*w*length_m;
	VERTEX.y+=sin(phase*.594)*length_m*.023*w;
	NORMAL.z-=cos(phase)*6.*k*w*NORMAL.x;
	if(UV2.x>.5) VERTEX.x+=sin(11.*TIME+UV.x*1.8)*.009*UV.y*sign(VERTEX.x);
}
void fragment(){
	vec3 pigment;
	float crest=.0;
	if(UV2.x>.5) {
		float rib=cos(115.*UV.x+1.45*sin(UV.y*2.718));
		crest=pow(.5+.5*rib,4.);
		pigment=mix(flank.rgb,fins.rgb,.53+.47*UV.y)*(.681+.19*UV.y+.38*crest);
		pigment*=1.-.51*smoothstep(.87,.998,UV.y);
	} else {
		float s=UV.x;
		float v=UV.y-.043*sin(6.283*s);
		float trunk=smoothstep(.177,.254,s);
		pigment=mix(belly.rgb,flank.rgb,smoothstep(.023,.47,v));
		pigment=mix(pigment,dorsum.rgb,smoothstep(.47,.93,v));
		if(pattern==0){
			float line=cos(59.318*v+.77*s);
			pigment*=1.-.55*trunk*smoothstep(.21,.44,v)*smoothstep(.37,.88,line);
			pigment*=1.-.72*exp(-length((UV-vec2(.244,.545))*vec2(94.,33.)));
		} else if(pattern==1){
			float bands=cos(53.*s+1.41*sin(v*3.67));
			pigment*=1.-.45*trunk*smoothstep(.13,.646,v)*smoothstep(-.46,.76,bands);
			pigment+=vec3(.15,.096,.048)*exp(-length((UV-vec2(.109,.605))*vec2(24.,16.)));
		} else {
			float line=abs(v-.453-.168*exp(-41.*pow(abs(s-.364),2.)));
			pigment=mix(pigment,vec3(.868,.578,.103),.72*trunk*(1.-smoothstep(.002,.034,line)));
			pigment*=1.-.55*exp(-length((UV-vec2(.24,.691))*vec2(52.,24.)));
		}
		vec2 scales=vec2(s,v)*(pattern==2 ? vec2(81.,34.) : (pattern==1 ? vec2(46.,22.) : vec2(38.,11.)));
		scales.x+=.5*mod(floor(scales.y),2.);
		vec2 cell=fract(scales)-.5;
		crest=trunk*smoothstep(.258,.477,length(cell*vec2(.871,1.)))*(.696+.29*hash21(floor(scales)));
		pigment*=1.-.327*crest;
		pigment+=vec3(.091,.124,.126)*crest*max(.0,cell.y*2.);
		float jaw=abs(v-.406-.76*s);
		pigment*=1.-.85*(1.-smoothstep(.012,.029,jaw))*(1.-smoothstep(.067,.123,s));
		float arc=abs(s-.208+.297*(v-.49)*(v-.49));
		pigment*=1.-.67*(1.-smoothstep(.002,.01,arc))*smoothstep(.094,.233,v)*(1.-smoothstep(.707,.849,v));
	}
	float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.),2.5);
	ALBEDO=pigment+vec3(.045,.073,.107)*rim;
	ROUGHNESS=.221+.162*crest;
	METALLIC=.269;
	SPECULAR=.638;
}
