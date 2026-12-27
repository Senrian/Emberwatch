shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D snow: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D marks: hint_normal, filter_linear_mipmap, repeat_enable;
varying vec2 lake;

void vertex(){
	lake=VERTEX.xz;
}

void fragment(){
	float strength=COLOR.r;
	float d=length(VERTEX);
	float line=UV.y;
	vec2 rough=texture(marks,lake*.57).xy-.5;
	float flakes=texture(snow,lake*.27).g;
	float grit=texture(snow,lake*1.46).g;
	float crackle=.019*sin(line*6.14)+.022*sin(line*3.13+COLOR.g*5.03);
	float across=UV.x+crackle+.17*rough.x+.077*(grit-.54);
	float aa=clamp(.56*fwidth(UV.x),.004,.48);
	float radius=(.024+.027*COLOR.g)*(.64+1.71*grit);
	float white=1.-smoothstep(radius-aa,radius+aa,abs(across));
	float deep=1.-smoothstep(.0,.25+aa,abs(across+.16));
	float bulge=(.12+.23*sin(line*.69)+.081*cos(line*2.15))*strength*(1.+.73*flakes+.49*rough.y);
	float echo=1.-smoothstep(.013-aa,.047+aa,abs(across-bulge-.142*rough.x));
	float flare=1.-smoothstep(.0,.72,abs(across));
	float bright=max(white*(.78+.26*flakes),.31*echo)+.106*flare;
	vec3 body=mix(vec3(.01,.081,.127),vec3(.63,.876,.97),bright);
	ALBEDO=body*(.76+.5*grit);
	ROUGHNESS=.27+.37*bright;
	SPECULAR=.51;
	ALPHA=clamp((bright+deep*.31)*(.57+.29*strength)*COLOR.b*(1.-smoothstep(.67,.98,abs(UV.x)))*(1.-smoothstep(155.,440.,d)),.0,.92);
}
