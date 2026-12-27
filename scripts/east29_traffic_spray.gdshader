shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
instance uniform float pump=0.;
varying float opacity;
varying vec2 corner;

float random(float p){
	p=fract(p*.1031);
	p*=p+33.33;
	p*=p+p;
	return fract(p);
}

void vertex(){
	float seed=VERTEX.y+104.332*VERTEX.x;
	float q=random(seed);
	float toward=random(seed+47.475);
	float a=VERTEX.x;
	float fan=.063+.947*toward;
	float speed=4.56+random(seed+8.12)*2.41;
	float drop=-.566-random(seed+18.712)*2.48;
	float impact=(sqrt(drop*drop+11.392)+drop)/9.81;
	float phase=fract(TIME/(impact+.153)+q);
	float t=min(impact,phase*(impact+.153));
	float spread=max(.0,phase*(impact+.153)-impact);
	vec3 origin=vec3(.769*a,.579,2.404);
	vec3 v=vec3(sin(fan)*a*speed,drop,cos(fan)*speed);
	vec3 p=origin+v*t-vec3(.0,4.905*t*t,.0);
	p.z+=.461*t*t*pump;
	vec3 tangent=normalize(v-vec3(.0,9.81*t,.0));
	vec3 side=normalize(cross(tangent,vec3(.0,1.,.0)));
	float width=.004+.007*t/impact;
	float h=.029+.043*random(seed+1.6789);
	if(spread>.0){
		p.y=.018+spread*(.769-4.89*spread);
		p.xz+=v.xz*.321*spread;
		p.z+=pump*spread;
		tangent=normalize(vec3(.0,.28,1.));
		width=.021;
		h=.047;
	}
	corner=vec2((VERTEX.z==1. || VERTEX.z==2.)?1.:-1.,VERTEX.z>=2.?1.:-1.);
	VERTEX=p+tangent*h*corner.y+side*width*corner.x;
	opacity=(.21+.32*q)*(1.-smoothstep(.0,.15,spread));
}
void fragment(){
	ALBEDO=vec3(.713,.811,.857);
	ALPHA=opacity*(1.-smoothstep(.18,1.,dot(corner,corner)));
}
