shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform float clock;
uniform float wind;
varying vec4 layer;
float hash(vec2 p){
	vec3 f=fract(p.xyx*vec3(.103,.121,.097));
	f+=dot(f,f.yzx+27.3);
	return fract((f.x+f.y)*f.z);
}
float field(vec2 p) {
	vec2 f=fract(p),q=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(q),hash(q+vec2(1.,0.)),f.x),mix(hash(q+vec2(0.,1.)),hash(q+1.),f.x),f.y);
}
void vertex() {
	float seed=INSTANCE_CUSTOM.x;
	float t=clamp((clock-INSTANCE_CUSTOM.y)/(1.45+INSTANCE_CUSTOM.z*1.09),0.,1.);
	vec3 up=MODEL_MATRIX[1].xyz;
	vec3 drift=MODEL_MATRIX[2].xyz;
	vec3 p=MODEL_MATRIX[3].xyz+drift*(t-.5)*4.32;
	vec3 right=normalize(cross(up,CAMERA_POSITION_WORLD-p)+vec3(.0001,0.,0.));
	vec3 n=normalize(up+.1*drift);
	float w=(1.95+1.19*seed)*(.74+.4*t);
	float h=.21+.19*INSTANCE_CUSTOM.w+.12*t;
	p+=right*w*VERTEX.x+up*((VERTEX.y+.5)*h+.008);
	VERTEX=(VIEW_MATRIX*vec4(p,1.)).xyz;
	MODELVIEW_MATRIX=mat4(1.);
	NORMAL=mat3(VIEW_MATRIX)*n;
	layer=vec4(seed,t,dot(right,drift),INSTANCE_CUSTOM.w);
}
void fragment() {
	float t=layer.y;
	vec2 p=UV*vec2(4.5,2.)+vec2(-t*layer.z*4.,layer.x*7.-t*.5);
	float curl=field(p+.45*field(p*2.));
	float band=field(p*vec2(3.,4.)+4.*curl);
	float y=abs(UV.y-.76+.21*(curl-.47));
	float foam=(1.-smoothstep(.0,.50,y))*(1.-smoothstep(.18,.5,abs(UV.x-.5)));
	float turbulence=smoothstep(.13,.91,.62*curl+.38*band);
	float life=smoothstep(0.,.25,t)*(1.-smoothstep(.52,1.,t));
	ALBEDO=vec3(.69,.77,.88);
	ROUGHNESS=.98;
	ALPHA=foam*turbulence*life*(.2+.26*layer.w)*wind;
}
