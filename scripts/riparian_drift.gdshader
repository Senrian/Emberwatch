shader_type spatial;
render_mode cull_disabled,world_vertex_coords,diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D basin:filter_linear,repeat_disable;
uniform vec4 grid;
varying vec3 tint;
vec2 rotate_around(vec2 p, float angle) {
	float c=cos(angle),s=sin(angle);
	return mat2(vec2(c,s),vec2(-s,c))*p;
}
void vertex(){
	vec3 start=MODEL_MATRIX[3].xyz;
	vec3 leaf=VERTEX-start;
	float seed=seed_at(start.xz);
	float off=seed_at(start.zx);
	float period=11.2+13.9*seed;
	float sec=fract(TIME/period+off)*period;
	vec4 below=textureLod(basin,(start.xz-grid.xy+.5)/grid.zw,0.);
	float hang=.93+.42*seed+.38*max(.0,start.y-max(below.x,below.z));
	float air=min(1.,sec/hang);
	float rest=smoothstep(.68,1.,air);
	float age=max(.0,sec-hang);
	float swell=sin(.17*start.x+.31*start.z-TIME*2.72);
	float wind=gust(start.xz,TIME);
	float speed=length(INSTANCE_CUSTOM.xy)-.5;
	vec2 river=normalize(INSTANCE_CUSTOM.xy);
	vec2 normal=vec2(-river.y,river.x);
	float afloat=1.-smoothstep(-.167,.034,below.x-below.z);
	float drift=afloat*age*(.25+.31*off+.77*speed);
	vec2 swing=vec2(.239,.173)*air*(.51+.59*seed+.63*climate.x);
	swing+=normal*sin(1.31*age+off*9.14)*.11*afloat;
	swing+=vec2(.37,.36)*sin(sec*5.1+seed*8.)*air*(1.-rest);
	vec2 trail=river*drift+swing;
	float spin=seed*6.34+(min(sec,hang)+age*afloat)*.73+wind*.14*max(1.-rest,afloat);
	leaf.xy=rotate_around(leaf.xy,(.87*sin(8.*sec)+.34*swell)*(1.-rest));
	leaf.yz=rotate_around(leaf.yz,sin(.82*sec+off)*1.14*(1.-rest));
	leaf.xz=rotate_around(leaf.xz,spin);
	leaf*=smoothstep(.0,.31,sec)*(1.-smoothstep(period-1.4,period,sec));
	vec2 xz=start.xz+trail+leaf.xz;
	vec4 field=textureLod(basin,(xz-grid.xy+.5)/grid.zw,0.);
	float along=INSTANCE_CUSTOM.z+dot(trail,river);
	float across=INSTANCE_CUSTOM.w+dot(trail,normal);
	// Same displacement and arc length as the river surface.
	float phase=along*1.62-TIME*2.83;
	float flex=.022*sin(phase+across*.63)+.031*sin(phase*.48-across*1.67)+.012*cos(phase*2.3+across*2.56);
	float surface=max(field.x,field.z+flex*(.61+speed*1.68))+.013;
	float height=mix(start.y,surface,air)+(.064*swell+.087*wind)*(1.-rest)*air;
	VERTEX=vec3(xz.x,height+leaf.y,xz.y);
	tint=mix(vec3(.202,.073,.014),vec3(.574,.236,.028),seed);
	tint=mix(tint,vec3(.308,.347,.084),smoothstep(.63,.97,off));
}
void fragment(){
	if(dot(NORMAL,VIEW)<.0) NORMAL=-NORMAL;
	float vein=1.-smoothstep(.02,.065+fwidth(UV.x),abs(UV.x-.5));
	ALBEDO=tint*(.74+.25*vein+.13*UV.y);
	BACKLIGHT=tint*.16;
	ROUGHNESS=.61;
	SPECULAR=.21;
}
