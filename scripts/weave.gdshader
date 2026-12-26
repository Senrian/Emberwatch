shader_type spatial;
render_mode diffuse_burley;
uniform vec3 rug : source_color = vec3(.419,.165,.133);
void fragment(){
	vec2 q=abs(UV-.5);
	float edge=max(q.x,q.y);
	vec3 red=rug;
	vec3 ochre=vec3(.34,.151,.061);
	vec3 navy=vec3(.014,.042,.049);
	float thread=sin(UV.x*1625.)*cos(UV.y*1849.)*.095;
	vec3 c=mix(red,navy,step(.39,edge));
	vec2 knot=abs(fract((UV-.5)*vec2(7.,9.)+.5)-.5);
	float a=knot.x+knot.y;
	float medallion=q.x+q.y;
	if(edge<.39){
		c=mix(c,ochre*.57,step(.31,a)*step(a,.37));
		if(medallion<.325)c=navy;
		if(medallion<.29)c=ochre;
		if(medallion<.265)c=red*.72;
		if(medallion<.213)c=navy;
		if(medallion<.187)c=mix(ochre,red,step(.44,a));
		if(medallion<.115)c=red;
		if(medallion<.079)c=navy;
	}
	if(edge>.414 && edge<.466)c=mix(ochre,red,step(.34,a));
	if(abs(edge-.384)<.005 ||abs(edge-.481)<.005)c=ochre;
	ALBEDO=c*(.83+thread+.132*sin(UV.y*1103.)+.051*sin(UV.x*1330.));
	ROUGHNESS=.96;
}
