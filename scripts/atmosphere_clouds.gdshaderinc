// Shared by the playable terrain and the distant ranges. The same projected
// cloud field also drives local sun intensity and the sky above the player.
uniform sampler2D atmosphere_clouds : repeat_enable, filter_linear_mipmap;
uniform vec4 atmosphere_drift=vec4(0.);   // UV translation and altitude correction
uniform vec4 atmosphere_light=vec4(0.);   // daylight, horizon slope, west, local exposure

float atmosphere_hash(vec2 p) {
	vec3 t=fract(p.xyx*vec3(.103,.121,.097));
	t+=dot(t,t.yzx+28.1);
	return fract((t.x+t.z)*t.y);
}

float atmosphere_shade(vec3 point) {
	if(atmosphere_light.w<=.0){
		vec2 p=point.xz*.0038+vec2(TIME*.0022,.0);
		vec2 i=floor(p);
		vec2 q=fract(p);
		q=q*q*(3.-2.*q);
		float x=mix(atmosphere_hash(i),atmosphere_hash(i+vec2(1.,0.)),q.x);
		float y=mix(atmosphere_hash(i+vec2(.0,1.)),atmosphere_hash(i+1.),q.x);
		return .67+.41*smoothstep(.22,.71,mix(x,y,q.y));
	}
	vec2 uv=point.xz/6144.+atmosphere_drift.xy-point.y*atmosphere_drift.zw;
	float cloud=textureLod(atmosphere_clouds,uv,.36).r;
	float shade=mix(.925,1.076-.454*cloud,atmosphere_light.x);
	if(atmosphere_light.y<.94) {
		vec2 horizon=textureLod(atmosphere_clouds,clamp(point.xz/6144.+.5,vec2(.001),vec2(.999)),.0).ba;
		float ridge=mix(horizon.x,horizon.y,atmosphere_light.z);
		float occlusion=smoothstep(atmosphere_light.y-.072,atmosphere_light.y+.102,ridge);
		shade*=1.-occlusion*.484*atmosphere_light.x;
	}
	return shade*atmosphere_light.w;
}
