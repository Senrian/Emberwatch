shader_type spatial;
render_mode cull_disabled;
varying vec3 tint;
varying vec3 local;
uniform float drift=0.0;
void vertex(){
	vec3 world=MODEL_MATRIX[3].xyz;
	float shift=world.x*2.42+world.z*.79;
	if(drift>.01) {
		float h=fract(TIME*.168+shift*.171);
		float angle=TIME*2.16+shift;
		VERTEX.xz*=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		VERTEX.y*=.018;
		VERTEX+=vec3(h*8.4+2.4*sin(9.66*h+shift),4.4*(1.-h),3.43*cos(h*7.7-shift))*3.1;
	}
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind=TIME*2.071;
	VERTEX.x+=.059*sin(p.z*2.7+wind)*cos(p.x*.716+TIME);
	VERTEX.z+=.043*sin(p.x*4.71+TIME*1.413);
	tint=COLOR.rgb;
	local=VERTEX;
}
void fragment(){
	vec3 nf=normalize(NORMAL);
	if(!FRONT_FACING)nf=-nf;
	NORMAL=nf;
	vec2 leaf=UV-.5;
	float radius=length(leaf);
	if(tint.r>tint.g*1.17){
		float r2=radius*2.73;
		float petal=cos(atan(leaf.y,leaf.x+.0001)*5.);
		float rim=.963+.216*petal-.122*smoothstep(.784,.997,petal);
		if(r2>rim)discard;
		vec3 shade=mix(tint*vec3(.517,.31,.35),tint*1.034,smoothstep(.0,1.,r2));
		float dotwork=1.-smoothstep(.079,.119,length(leaf));
		ALBEDO=mix(shade,vec3(.625,.391,.114),dotwork*.693);
	}else{
		if(abs(leaf.x)+abs(leaf.y)*.58>.352)discard;
		ALBEDO=tint*(.78+.16*UV.y);
	}
	ROUGHNESS=.904;
	BACKLIGHT=ALBEDO*.327;
	EMISSION=tint*.013;
}
