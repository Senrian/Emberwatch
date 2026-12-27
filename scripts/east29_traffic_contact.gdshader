shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Screen-space contact projected onto the actual visible road surface.
// The thin receiver volume follows the suspension. It never fights the
// road for depth and cannot draw through a bridge, kerb or hillside.
uniform sampler2D road_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 chassis=vec2(.927,2.344);
uniform vec2 axles=vec2(-1.432,1.378);
uniform vec2 track=vec2(.853,.853);
uniform vec2 patch=vec2(.144,.277);
uniform float strength=.655;
varying flat vec3 origin_view;
varying flat vec3 axis_x;
varying flat vec3 axis_y;
varying flat vec3 axis_z;
varying flat float reach;
void vertex(){
	origin_view=MODELVIEW_MATRIX[3].xyz;
	axis_x=MODELVIEW_MATRIX[0].xyz;
	axis_x/=dot(axis_x,axis_x);
	axis_y=MODELVIEW_MATRIX[1].xyz;
	axis_y/=dot(axis_y,axis_y);
	axis_z=MODELVIEW_MATRIX[2].xyz;
	axis_z/=dot(axis_z,axis_z);
	reach=1.-smoothstep(41.,82.,length(origin_view));
}
void fragment(){
	float depth=textureLod(road_depth,SCREEN_UV,0.).r;
	vec4 vs=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	vec3 rel=vs.xyz/max(vs.w,.00001)-origin_view;
	vec3 local=vec3(dot(rel,axis_x),dot(rel,axis_y),dot(rel,axis_z));
	float h=abs(local.y+.031);
	float receiver=1.-smoothstep(.094,.249,h);
	vec2 q=abs(local.xz)-chassis*vec2(.72,.848);
	float dist=length(max(q,vec2(0.)))+min(max(q.x,q.y),.0);
	float skirt=1.-smoothstep(-.289,.519,dist);
	float occlusion=1.-smoothstep(-.298,.126,dist);
	float axle=step(axles.x+axles.y,2.*local.z);
	vec2 delta=vec2(abs(local.x)-mix(track.x,track.y,axle),local.z-mix(axles.x,axles.y,axle))/patch;
	float ds=dot(delta,delta);
	float tread=.673*exp(-ds)+.258*exp(-ds*.257);
	float soft=(.476*skirt+.391*occlusion)*strength;
	ALBEDO=vec3(.0051,.0071,.0092);
	ALPHA=receiver*reach*(1.-(1.-soft)*(1.-tread));
}
