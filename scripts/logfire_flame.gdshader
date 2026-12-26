shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_draw_never, depth_test_disabled, fog_disabled;

uniform sampler2D zbuf : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler3D grain : filter_linear, repeat_enable;
uniform vec3 extent;
uniform bool outside;
uniform bool economy;
varying vec3 local_pos;
varying vec3 eye;

vec4 puff(vec3 p){
	return textureLod(grain,(p+.5)/48.,0.)-.5;
}

void vertex(){
	local_pos=VERTEX;
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}

void fragment(){
	vec3 dir=normalize(local_pos-eye);
	vec3 n=min((-.5*extent-eye)/dir,(.5*extent-eye)/dir);
	float start=max(0.,max(max(n.x,n.y),n.z));
	vec4 depth=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,textureLod(zbuf,SCREEN_UV,0.).r,1.);
	float finish=min(length(local_pos-eye),length(depth.xyz)/max(.000001,depth.w));
	if(finish<=start) discard;

	float t=TIME*(outside?1.4:1.64)+(outside?6.:0.);
	int count=(start>15.)?9:((start>5.)?17:(economy?19:31));
	float ds=(finish-start)/float(count);
	float jitter=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	vec3 ray=(eye+dir*(start+ds*jitter))/extent+vec3(0.,.5,0.);
	vec3 dr=dir*ds/extent;
	vec3 color=vec3(0.);
	float trans=1.;
	float wind=outside?.12+.08*sin(t*.57):-.075;
	for(int i=0;i<count;i++){
		vec3 point=ray+dr*float(i);
		float y=point.y;
		vec2 u=point.xz*2.;
		if(y<.046 || dot(u,u)>1.02) continue;
		float bound=1.-smoothstep(.73,1.,dot(u,u));
		u.x-=wind*y;
		vec3 pos=vec3(u.x*(outside?2.9:1.86),y*2.12-t,u.y*3.56);
		vec4 a=puff(pos);
		vec4 b=puff(pos*2.4+vec3(.17*t,.31*t,3.)+a.xyz*1.42);
		vec4 c=puff(pos*6.45+b.rgb*1.98);
		vec2 q=u+(a.gb*.64+b.ba*.21+c.xy*.056)*(.5+y);
		float shell=length(q*vec2(1.,outside?1.:.86));
		float strength=.693-shell*.795-y*.81;
		if(!outside){
			strength=max(strength,.511-length(vec2(q.x+.11,abs(q.y)-.41))*.87-y*.71);
		}
		float noise=.59*a.r+.392*b.g+.186*c.r;
		float f=strength+noise-.07;
		float mask=smoothstep(.046,.103,f)*smoothstep(.067,.225,y+.11*b.x);
		mask*=bound*(1.-smoothstep(.76,1.,y));
		if(mask<.001) continue;
		float heat=smoothstep(.034,.41,f+.38*b.x+.23*c.z);
		float oxygen=1.-smoothstep(.17,.285,y+.064*a.r);
		vec3 flame=mix(vec3(1.69,.074,.003),vec3(4.29,.642,.009),smoothstep(0.,.5,heat));
		flame=mix(flame,vec3(7.12,2.76,.286),smoothstep(.41,1.,heat));
		flame=mix(flame,vec3(.021,.49,.94),oxygen*(1.-smoothstep(.21,.56,heat)));
		mask*=.8+.42*sin(39.*f+4.*c.z);
		float alpha=1.-exp(-mask*(6.42-y*4.78)*ds/extent.y);
		color+=trans*alpha*flame;
		trans*=1.-alpha;
		if(trans<.013)break;
	}
	ALBEDO=color/max(.0001,1.-trans);
	ALPHA=1.-trans;
}
