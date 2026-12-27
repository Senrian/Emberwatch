shader_type spatial;
render_mode cull_disabled, unshaded;
// Static diamond topology. Cork positions come from the same eleven float
// objects in the simulation. Endpoint interpolation keeps the rope taut.
uniform vec3 corks[11];
uniform float stretch=.0;
varying float edge;
void vertex(){
	float u=clamp(VERTEX.x,.0,10.);
	float progress=clamp(VERTEX.y,.0,1.);
	int i=min(9,int(floor(u)));
	vec3 tip=mix(corks[i],corks[i+1],u-float(i));
	float side=(u-5.)*.2;
	vec3 source=vec3(.93*side,1.566,3.571);
	VERTEX=mix(source,tip,progress);
	VERTEX.y-=stretch*sin(3.14159265*progress)*(.22+.291*(1.-side*side));
	edge=step(.99,abs(side))+step(.99,progress);
}
void fragment(){
	ALBEDO=mix(vec3(.139,.297,.178),vec3(.545,.523,.382),clamp(edge,.0,1.));
}
