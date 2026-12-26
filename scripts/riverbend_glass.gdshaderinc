uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D opaque : hint_screen_texture, filter_linear, repeat_disable;
// March in perspective-correct reverse Z. The sky beyond the visible
// opaque bank is left to the reflection probe. Reject the far side of
// an occlusion instead of smearing a foreground leaf onto the stream.
vec4 bank_reflection(vec3 ray,mat4 projection,vec2 uv,float z){
	vec4 at=projection*vec4(ray,0.);
	if(at.w<=.037)return vec4(.0);
	vec3 span=vec3(at.xy*.5,at.z)/at.w-vec3(uv-.5,z);
	vec2 exit_at=(sign(span.xy)*.4985+.5-uv)/(span.xy+vec2(.0000001));
	float stop_at=min(1.,min(abs(exit_at.x),abs(exit_at.y)));
	float lo=0.;
	float hi=-1.;
	for(int j=1;j<=9;j++){
		float u=float(j*j)*.01234531*stop_at;
		vec2 q=uv+span.xy*u;
		if(any(greaterThan(abs(q-.5),vec2(.498))))break;
		float scene=textureLod(scene_depth,q,0.).r;
		if(scene>z+span.z*u && scene<z*.999){hi=u;break;}
		lo=u;
	}
	if(hi<0.)return vec4(0.);
	for(int j=0;j<3;j++){
		float u=.5*(lo+hi);
		float scene=textureLod(scene_depth,uv+span.xy*u,0.).r;
		if(scene>z+span.z*u && scene<z*.999)hi=u;
		else lo=u;
	}
	vec2 q=uv+span.xy*hi;
	vec2 margin=.5-abs(q-.5);
	float front=textureLod(scene_depth,q,0.).r;
	float overlap=abs(front-z-span.z*hi)/max(z,.000001);
	float safe=smoothstep(.012,.114,min(margin.x,margin.y))*(1.-smoothstep(.07,.32,overlap));
	return vec4(textureLod(opaque,q,0.).rgb,safe);
}
