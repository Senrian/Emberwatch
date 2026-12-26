shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform vec3 color : source_color;
uniform float wind=.55;
varying vec2 uv;

void vertex(){
	uv=UV;
	float t=TIME*2.8+MODEL_MATRIX[3].x*.127;
	float slack=UV.y*UV.y;
	float gust=sin(t-.194*sin(t)+UV.x*3.62+UV.y*7.84);
	VERTEX.z+=slack*(.09+wind*.13*(1.+gust));
	VERTEX.z+=.048*sin(UV.x*29.+t*1.211+UV.y*6.31)*UV.y;
	VERTEX.y+=.116*slack*(1.-abs(2.*UV.x-1.))+.052*slack*gust;
	VERTEX.x+=slack*.064*sin(t*.716+UV.y*1.26);
}

float band(float d,float r){return 1.-smoothstep(r-.004,r+.003,abs(d));}
void fragment(){
	vec2 p=(uv-vec2(.5,.422))*vec2(1.,2.133);
	float x=abs(p.x);
	float fade=.911+.049*sin(uv.x*676.)*cos(uv.y*1309.)-.139*smoothstep(.43,.5,x);
	float trim=band(x-.433,.018)+band(x-.388,.006)+band(uv.y-.09,.007)+band(uv.y-.927,.008);
	float ring=band(length(p)-.313,.011)+band(length(p)-.266,.004);
	float compass=1.-smoothstep(.194,.201,min(x+abs(p.y)*4.,x*3.+abs(p.y)*.481));
	float needle=1.-smoothstep(.05,.065,length(p));
	vec3 ink=mix(color,vec3(.648,.503,.232),clamp(trim+ring,.0,1.));
	vec3 crest=mix(vec3(.689,.561,.347),vec3(.482,.188,.028),needle);
	ALBEDO=mix(ink,crest,compass)*fade;
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ROUGHNESS=.96;
}
