shader_type spatial;
render_mode blend_mix,depth_draw_never,unshaded;
uniform float strength=.42;
varying vec3 source;
varying float phase;
void vertex(){
	phase=fract(MODEL_MATRIX[3].x*.831+MODEL_MATRIX[3].z*.492)*6.283185;
	source=VERTEX;
	float t=TIME*1.965+phase;
	float y=source.y+.5;
	VERTEX.x+=.117*y*sin(t+6.*y)-.072*y;
	VERTEX.z+=.073*y*cos(t*.946+8.*y);
}
void fragment(){
	float h=clamp(source.y+.5,.0,1.);
	float a=TIME*2.314+phase;
	vec2 center=vec2(.084*sin(7.*h-a),.093*cos(8.3*h-a*.925))*h;
	float d=length(source.xz-center);
	float plume=exp(-d*d*9.6)*(.75+.25*sin(h*18.74-a*1.92+source.x*8.34));
	float fade=(1.-smoothstep(.186,.937,h))*smoothstep(.011,.072,h)*pow(abs(dot(NORMAL,VIEW)),1.551);
	ALBEDO=vec3(.87,.815,.76);
	ALPHA=.79*strength*plume*fade;
}
