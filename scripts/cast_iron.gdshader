shader_type spatial;
render_mode unshaded;
varying float offset;
float ember(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1051,.1371,.1324));
	q+=dot(q,q.yzx+34.49);
	return fract((q.x+q.y)*q.z);
}
float heat(vec2 p){
	vec2 cell=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(ember(cell),ember(cell+vec2(1.,0.)),f.x),
		mix(ember(cell+vec2(0.,1.)),ember(cell+1.),f.x),f.y);
}
void vertex(){
	offset=MODEL_MATRIX[3].x;
}
void fragment(){
	vec2 q=vec2(UV.x,1.-UV.y);
	float t=TIME*2.67+offset;
	float sway=.104*sin(t+q.y*3.21)+.03*sin(t*1.271+q.y*8.);
	vec2 p=vec2(6.*(q.x+sway*q.y),3.1*q.y-t);
	float f=heat(p)*.65+heat(p*2.21+vec2(4.62,t*.32))*.23+heat(p*4.47)*.12;
	float ash=1.-smoothstep(.3,.52,abs(q.x-.5));
	float h=(.13+f*.84)*(.27+.73*ash);
	float glow=clamp((h-q.y)*2.78+.12,0.,1.);
	vec3 coals=mix(vec3(.063,.013,.003),vec3(.58,.085,.004),ash*f);
	vec3 fire=mix(vec3(1.64,.18,.005),vec3(2.9,1.31,.131),smoothstep(.58,1.,glow));
	ALBEDO=mix(coals,fire,smoothstep(0.,1.,glow))*(.86+.14*heat(84.*UV));
}
