shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
instance uniform vec4 roast=vec4(.84,.75,.0,.0);
varying vec3 local;
varying vec3 n;
float rand(vec3 x) {
	x=fract(x*.1031);
	x+=dot(x,x.zxy+31.34);
	return fract((x.x+x.y)*x.z);
}
float noise3(vec3 p) {
	vec3 i=floor(p),f=fract(p);
	f*=f*(3.-2.*f);
	vec2 z=mix(
		vec2(rand(i),rand(i+vec3(0,0,1))),
		vec2(rand(i+vec3(1,0,0)),rand(i+vec3(1,0,1))),f.x);
	vec2 w=mix(
		vec2(rand(i+vec3(0,1,0)),rand(i+vec3(0,1,1))),
		vec2(rand(i+vec3(1,1,0)),rand(i+vec3(1,1,1))),f.x);
	vec2 r=mix(z,w,f.y);
	return mix(r.x,r.y,f.z);
}
void vertex(){
	local=VERTEX;
	n=NORMAL;
	float a=roast.w;
	float offset=round(VERTEX.x/.127)*.127;
	mat2 spin=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
	VERTEX.xy=spin*(VERTEX.xy-vec2(offset,0.))+vec2(offset,0.);
	NORMAL.xy=spin*NORMAL.xy;
}
void fragment(){
	float seasoning=noise3(local*435.);
	float grain=noise3(local*vec3(104.,125.,72.));
	float fat=noise3(local*vec3(37.,93.,14.));
	vec3 c=COLOR.rgb;
	float side=smoothstep(-.68,.68,n.y);
	float burn=mix(roast.x,roast.y,side)*(.885+grain*.19+seasoning*.06);
	float marks=smoothstep(.821,.992,cos(local.x*95.2+fat*.43));
	float toasted=smoothstep(.67,1.12,burn+marks*.142);
	if (COLOR.a<.3) {
		ALBEDO=mix(vec3(.42,.245,.071),vec3(.713,.477,.212),seasoning)*(.771+.3*grain);
		ROUGHNESS=.74;
	} else {
		vec3 crust=mix(c,vec3(.427,.153,.048),.47);
		float browning=smoothstep(.22,.75,burn);
		vec3 cooked=mix(c,crust,browning);
		cooked+=vec3(.26,.194,.111)*smoothstep(.59,.76,fat)*(1.-browning*.51);
		cooked=mix(cooked,vec3(.037,.014,.006),toasted);
		cooked*=.57+.39*grain+.34*seasoning;
		cooked+=vec3(.265,.185,.095)*smoothstep(.83,.95,seasoning);
		ALBEDO=cooked;
		ROUGHNESS=mix(.293,.87,toasted)+grain*.14;
		SPECULAR=.476;
	}
	EMISSION=vec3(.15,.025,.004)*max(0.,-NORMAL.y)*roast.z;
}
