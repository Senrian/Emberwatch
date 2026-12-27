shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/garden29_colors.gdshaderinc"

// 0 = branch tips, 1 = ground, 2 = falling.
uniform int stage=0;
uniform bool blossom=false;
uniform vec3 traveler=vec3(10000.);
varying vec3 pigment;
varying vec3 n_world;

void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float age=INSTANCE_CUSTOM.r;
	float seed=INSTANCE_CUSTOM.b;
	float tone=age+.23*(COLOR.g-.5);
	float remote=length(CAMERA_POSITION_WORLD-root);
	float end=stage==0?27.:48.;
	float size=1.-smoothstep(end*.67,end,remote);
	vec3 normal=NORMAL;
	vec3 offset=(VERTEX-root)*size;
	vec3 tint=acer(tone);
	if(blossom)tint=COLOR.g>.4 ? mix(vec3(.92,.64,.61),vec3(.99,.94,.84),UV.y) : vec3(.93,.59,.123);
	if(stage==0){
		float wind=sin(dot(VERTEX,vec3(1.23,1.87,.82))-TIME*(3.84+age));
		offset.xz+=wood_motion(VERTEX,root,TIME);
		offset+=vec3(.019,.012,.009)*wind;
	}else if(stage==1){
		vec2 foot=VERTEX.xz-traveler.xz;
		float press=1.-smoothstep(.01,.48,dot(foot,foot));
		offset.xz+=foot*press*.42;
		offset.y+=press*.041;
		tint*=.58+.32*seed;
	}else {
		float t=fract(TIME*(.093+.081*seed)+INSTANCE_CUSTOM.g);
		float angle=6.283185*t;
		float turn=5.*angle+age*8.;
		float s=sin(turn),c=cos(turn);
		mat2 spin=mat2(vec2(c,s),vec2(-s,c));
		float lean=sin(2.*angle+seed*10.);
		mat2 roll=mat2(vec2(cos(lean),sin(lean)),vec2(-sin(lean),cos(lean)));
		normal.xz=spin*normal.xz;
		normal.xy=roll*normal.xy;
		offset.xz=spin*offset.xz;
		offset.xy=roll*offset.xy;
		offset*=smoothstep(.0,.073,t)*(1.-smoothstep(.86,1.,t));
		float swing=.54+.52*seed;
		offset+=vec3(swing*sin(2.*angle+seed*6.283),(.0+1.-t)*(2.6+1.57*seed)+.13+.071*sin(4.*angle),swing*cos(angle*2.));
		offset.x+=(1.37+1.26*climate.x)*t;
	}
	n_world=normalize(normal+vec3(.0,.18,.0));
	VERTEX=root+offset;
	pigment=tint*COLOR.r*(1.-.22*climate.y);
}

void fragment(){
	float serration=abs(UV.x-.5);
	float midrib=1.-smoothstep(.004,.019,serration);
	float vein=1.-smoothstep(.005,.019,abs(fract(UV.y*7.-serration*2.)-.5));
	float trace=(.26*midrib+.11*vein)*(1.-smoothstep(.034,.116,fwidth(UV.x)));
	ALBEDO=pigment*(1.+trace);
	NORMAL=mat3(VIEW_MATRIX)*normalize(n_world);
	ROUGHNESS=.86-.23*climate.y;
	BACKLIGHT=pigment*.37;
}
