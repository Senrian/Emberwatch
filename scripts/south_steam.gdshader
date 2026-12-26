shader_type spatial;
render_mode blend_mix,depth_draw_never,unshaded;
uniform float strength=.5;
varying vec3 source;
void vertex(){
	source=VERTEX;
	VERTEX.x+=.081*sin(TIME*2.83+VERTEX.y*6.)*(VERTEX.y+.5);
}
void fragment(){
	float y=source.y+.5;
	float thread=sin(y*9.-TIME*2.67)*y*.25;
	float glow=exp(-length(source.xz-vec2(thread,0.))*7.);
	float puff=sin(17.*y-3.17*TIME+.33*sin(13.*source.z))*.29+.68;
	float skirt=pow(abs(dot(NORMAL,VIEW)),.45);
	ALBEDO=vec3(.916,.865,.781);
	ALPHA=glow*puff*skirt*strength*(1.-smoothstep(.286,.926,y));
}
