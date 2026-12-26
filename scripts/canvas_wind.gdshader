shader_type spatial;
render_mode cull_disabled;
uniform vec3 cloth : source_color;
uniform vec3 trim : source_color;
uniform float seed;
uniform float panels;
void vertex(){
	float gust=TIME*1.41+seed;
	float edge=UV.y;
	VERTEX.y+=edge*.032*sin(7.2*UV.x+gust)+.119*pow(abs(UV.x*2.-1.),1.82);
	VERTEX.z+=edge*edge*(.068*sin(gust*1.34+UV.x*9.)+.033*cos(gust*.85-UV.x*13.));
	VERTEX.y+=.018*edge*sin(UV.x*panels*6.283);
}
void fragment(){
	float stitch=fract(UV.x*panels);
	float stripe=1.-smoothstep(.009,.019,min(stitch,1.-stitch));
	float tip=smoothstep(.90,.96,UV.y);
	float seam=1.-smoothstep(.004,.009,abs(UV.y-.86));
	float thread=sin(UV.x*282.)*cos(UV.y*100.)*.047;
	ALBEDO=mix(cloth,trim,max(max(tip,seam),stripe))*(.84+thread+.126*sin(6.283*stitch));
	ROUGHNESS=.914;
}
