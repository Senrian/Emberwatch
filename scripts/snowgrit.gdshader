shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform float clock;
uniform float wind;
varying vec3 drift;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.103,.107,.113));
	q+=dot(q,q.yzx+33.12);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,.0)),f.x),mix(hash(i+vec2(.0,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
	float age=max(.0,clock-INSTANCE_CUSTOM.y);
	float n=INSTANCE_CUSTOM.x;
	float side=INSTANCE_CUSTOM.z;
	float power=abs(INSTANCE_CUSTOM.w);
	float mist=1.-step(.0,INSTANCE_CUSTOM.w);
	float life=mix((.14+.207*n)*power,.64+.37*n,mist);
	float t=clamp(age/life,.0,1.);
	vec3 p=MODEL_MATRIX[3].xyz;
	vec3 up=MODEL_MATRIX[1].xyz;
	vec3 back=-MODEL_MATRIX[2].xyz;
	vec3 lateral=MODEL_MATRIX[0].xyz;
	float height=mix(max(.0,4.9*age*(life-age)),.01+t*(.076+.082*n),mist);
	p+=up*height+back*((.37+.49*n)*power*age)+lateral*(side*age*.87);
	p+=vec3(.14+.95*wind,.0,-.09-.31*wind)*age;
	float size=mix(.0035+.008*n,(.093+.36*t)*power,mist);
	vec3 v=(VIEW_MATRIX*vec4(p,1.)).xyz;
	size*=1.-step(1.,t);
	v.xy+=VERTEX.xy*size*vec2(1.+mist*.61,1.-mist*.46);
	VERTEX=v;
	MODELVIEW_MATRIX=mat4(1.);
	NORMAL=mat3(VIEW_MATRIX)*normalize(vec3(.17,1.,.09));
	drift=vec3(t,mist,n);
}
void fragment(){
	float t=drift.x;
	float mist=drift.y;
	float d=length(UV*2.-1.);
	float n=noise(UV*7.+drift.z*19.);
	float smoke=1.-smoothstep(.02,.95,d+.27*n);
	float sparkle=1.-smoothstep(.29,1.,d);
	float plume=(1.-t)*(1.-t)*smoothstep(.0,.15,t);
	ALBEDO=vec3(.71,.79,.88);
	ROUGHNESS=.72;
	ALPHA=mix(sparkle*(1.-t),smoke*plume*(.43+.16*wind),mist);
}
