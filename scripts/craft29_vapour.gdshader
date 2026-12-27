shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled, shadows_disabled, fog_disabled;

// Thin columns rising from open vessels. A single shared surface is used by
// all hearths. The nearest steam fades before it can cover the player's view.
instance uniform float offset = 0.;
instance uniform float warmth = 0.;
instance uniform float chimney = 0.;
varying float fade;

float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1077,.1111,.0917));
	q+=dot(q,q.yzx+23.172);
	return fract((q.x+q.y)*q.z);
}
float value_noise(vec2 p) {
	vec2 q=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(q),hash(q+vec2(1.,0.)),u.x),mix(hash(q+vec2(0.,1.)),hash(q+vec2(1.,1.)),u.x),u.y);
}
void vertex() {
	vec3 across=INV_VIEW_MATRIX[0].xyz;
	vec3 rise=vec3(0.,1.,0.);
	vec3 camera=normalize(cross(across,rise));
	float t=TIME*.76+offset;
	float v=1.-UV.y;
	VERTEX.x+=v*(.087*sin(t+v*3.51)+.079*cos(t*.546+v*2.7));
	vec3 displacement=across*VERTEX.x*length(MODEL_MATRIX[0].xyz)+rise*VERTEX.y*length(MODEL_MATRIX[1].xyz);
	displacement+=vec3(chimney*.322,.0,.0)*v*v;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(across,0.),vec4(rise,0.),vec4(camera,0.),MODEL_MATRIX[3]);
	VERTEX=vec3(dot(displacement,across),dot(displacement,rise),dot(displacement,camera));
	float dist=length(MODELVIEW_MATRIX[3].xyz);
	fade=smoothstep(.19,.81,dist)*(1.-smoothstep(10.+13.*chimney,17.+23.*chimney,dist));
}
void fragment() {
	float t=TIME*mix(.72,.38,chimney)+offset;
	float v=1.-UV.y;
	float x=UV.x-.5;
	vec2 p=vec2(x*5.+offset,UV.y*4.7+t*1.96);
	float n=value_noise(p);
	float m=value_noise(p*2.11+vec2(.73*t+n,t*.41));
	float e=value_noise(p*4.88+vec2(n,t*2.12-m));
	float w=mix(.16,.43,smoothstep(.02,.81,v));
	float u=x+.079*(m-.5)+.023*sin(10.*v-3.*t);
	float roll=1.-smoothstep(w*.14,w,abs(u));
	float plume=(.45*n+.4*m+.15*e);
	float taper=smoothstep(.004,.08,v)*(1.-smoothstep(.14,1.,v));
	ALBEDO=mix(vec3(.88,.85,.78),vec3(.422,.402,.394),chimney);
	ALPHA=fade*taper*roll*smoothstep(.27,.744,plume)*(.29+.12*warmth+.193*chimney);
}