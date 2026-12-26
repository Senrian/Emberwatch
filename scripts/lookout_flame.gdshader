shader_type spatial;
render_mode cull_disabled;
uniform sampler2D turbulence : repeat_enable,filter_linear_mipmap;
uniform float power=1.;
void fragment(){
	vec2 p=UV;
	float now=TIME*.58;
	float a=texture(turbulence,p*.748+vec2(now*.06,now)).r;
	float b=texture(turbulence,p*1.719+vec2(sin(p.y+now*.14)*.69,now*1.511)).g;
	float c=texture(turbulence,p*.61+vec2(.191,now*.362)).b;
	float glow=smoothstep(.047,.931,p.y+.313*a+.242*b-.318);
	float core=smoothstep(.357,1.,p.y+.142*b+.422*c-.123);
	vec3 flames=mix(vec3(.25,.029,.001),vec3(1.,.219,.009),glow);
	flames=mix(flames,vec3(1.,.719,.093),core);
	ALBEDO=vec3(.051,.025,.019);
	ROUGHNESS=.435;
	EMISSION=flames*(.131+glow*2.07+core*1.8)*power;
}
