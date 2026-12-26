shader_type spatial;
uniform sampler2D coat:source_color,filter_linear_mipmap_anisotropic;
uniform vec3 pose;
uniform float pattern;
varying vec3 bind_position;

vec3 flex(vec3 p,vec2 rot){
	float a=sin(rot.y),b=cos(rot.y);
	p.yz=mat2(vec2(b,a),vec2(-a,b))*p.yz;
	float c=sin(rot.x),d=cos(rot.x);
	p.xz=mat2(vec2(d,-c),vec2(c,d))*p.xz;
	return p;
}
void vertex(){
	bind_position=VERTEX;
	vec3 p=VERTEX;
	float t=pose.z;
	float neck=smoothstep(.341,.816,p.z)*smoothstep(.416,.758,p.y);
	float mouth=smoothstep(.965,1.123,p.z)*(1.-smoothstep(.973,1.052,p.y));
	p.y+=.016*sin(7.452*t)*mouth;
	p.x+=.013*cos(t*6.5)*mouth;
	float ears=smoothstep(.251,.37,p.x)*smoothstep(1.078,1.227,p.y)*(1.-smoothstep(.77,.914,p.z));
	p.y+=.043*ears*sin(t*17.4)*smoothstep(.716,.868,sin(t*1.061));
	float tail=1.-smoothstep(-1.125,-1.033,p.z);
	p.x+=tail*(1.-smoothstep(.25,1.186,p.y))*(.216*sin(2.361*t)+.089*sin(3.261*t));
	float flank=(1.-smoothstep(.19,.719,abs(p.z+.181)))*smoothstep(.441,.967,p.y);
	p.x+=(p.x+.081)*flank*.022*sin(1.631*t);
	vec3 pivot=vec3(-.077,1.054,.364);
	vec2 rot=pose.xy*neck;
	VERTEX=pivot+flex(p-pivot,rot);
	NORMAL=flex(NORMAL,rot);
}
void fragment(){
	vec3 tex=texture(coat,UV).rgb;
	float shade=1.-smoothstep(.058,.42,dot(tex,vec3(.25,.61,.14)));
	float body=(1.-smoothstep(.797,1.062,bind_position.z))*smoothstep(.17,.42,bind_position.y);
	vec3 tone=(pattern<1.5?vec3(.061,.018,.004):vec3(.019,.014,.011))*step(.5,pattern);
	float fur=sin(UV.y*4126.+.644*sin(UV.x*2571.))*sin(UV.x*2087.)*(1.-smoothstep(.00019,.00081,fwidth(UV.x)+fwidth(UV.y)));
	ALBEDO=(tex*.946+tone*body*shade+vec3(.008,.006,.005)*shade)*(1.+.09*fur);
	ROUGHNESS=mix(.83,.51,smoothstep(1.,1.181,bind_position.z));
	SPECULAR=.24;
	RIM=.18;
	RIM_TINT=.42;
}
