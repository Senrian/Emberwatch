shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform float clock;
uniform float flake;
uniform float daylight;
uniform float shield;
uniform float density;
uniform float drift;
uniform vec3 cabin;
varying float strength;
varying float frost;
varying float shine;
void vertex(){
	// Wrap particles around the viewer in world space so walking doesn't drag the shower.
	vec4 seed=INSTANCE_CUSTOM;
	frost=smoothstep(seed.w-.08,seed.w+.08,flake);
	float v=mix(12.+seed.x*7.,.76+seed.z*.86,frost);
	vec3 speed=vec3(1.32,-v,.554);
	vec3 size=vec3(30.,19.,30.);
	vec3 point=seed.xyz*size+vec3(drift,-v*clock,.42*drift);
	point.xz+=frost*vec2(.56*sin(seed.y*81.+clock*1.27),.43*cos(clock*1.6+seed.z*31.));
	vec3 loc=mod(point-CAMERA_POSITION_WORLD+size*.5,size)-size*.5;
	float dist=length(loc);
	vec3 side=normalize(cross(loc,speed)+vec3(.0001));
	vec3 axis=mix(normalize(-speed),INV_VIEW_MATRIX[1].xyz,frost);
	side=mix(side,INV_VIEW_MATRIX[0].xyz,frost);
	float scale=.68+.69*seed.y;
	shine=(.30+.7*daylight)*scale;
	vec2 extent=mix(vec2(.011+dist*.00067,.16+.14*seed.z),vec2(.019+dist*.0009),frost);
	vec3 offset=(side*VERTEX.x*extent.x+axis*VERTEX.y*extent.y)*scale;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(CAMERA_POSITION_WORLD+loc+offset,1.);
	float near_cut=mix(.7,4.6,shield);
	strength=smoothstep(near_cut,near_cut+1.4,dist)*(1.-smoothstep(9.,14.8,dist));
	strength*=density*(1.-smoothstep(7.8,9.5,abs(loc.y)));
	vec3 inside=abs(CAMERA_POSITION_WORLD+loc-cabin);
	if(inside.x<5.6 && inside.y<5.1 && inside.z<4.6)strength=0.;
	vec3 town=CAMERA_POSITION_WORLD+loc-cabin;
	float z=abs(town.z-11.);
	float roof=abs(abs(town.x)-22.);
	if (roof<3.64 && min(z,abs(z-18.))<4.32 && town.y<5.74 && town.y>-.5)strength=0.;
}
void fragment(){
	vec2 coord=UV*2.-1.;
	float softness=max(0.,1.-dot(coord,coord));
	ALBEDO=mix(vec3(.54,.71,.85),vec3(.88,.95,1.),frost)*shine;
	ALPHA=strength*softness*mix(.43,.91,frost);
}
