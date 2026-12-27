shader_type spatial;
render_mode cull_disabled, unshaded;
// Twenty-one rising fish. Each set of foam dashes fades back into the sea
// before changing location. Stay in local space on the large southern map.
uniform float clock;
varying float gleam;

void vertex(){
	float school=VERTEX.x;
	float cycle=clock*(.61+.013*school)+.4547*school;
	float phase=fract(cycle);
	float angle=floor(cycle)*2.39+3.56*school;
	vec2 radial=vec2(cos(angle),sin(angle));
	vec2 center=radial*(5.+11.*sin(4.73*school+angle*.091));
	float r=.177+.991*phase;
	float a=angle-VERTEX.y-.531*VERTEX.z*(1.-phase);
	vec2 p=center+r*vec2(cos(a),sin(a));
	float y=.102+.031*cos(clock*4.7+school);
	VERTEX=vec3(p.x,y,p.y);
	gleam=1.-smoothstep(.29,1.,phase);
}
void fragment(){
	ALBEDO=mix(vec3(.074,.21,.246),vec3(.538,.889,.815),gleam);
}
