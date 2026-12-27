shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
// Soft canopy footprints for the middle distance, beyond real branch shadows.
uniform sampler2D elevation : filter_linear, repeat_disable;
uniform sampler2D basin : filter_linear, repeat_disable;
uniform vec4 grid;
uniform vec4 sunlight;
varying vec2 footprint;
varying float shade;
varying float snow;
float ground(vec2 xz) {
	vec2 relative = xz-grid.xy;
	if (relative.x>=0. && relative.y>=0. && relative.x<grid.z-1. && relative.y<grid.w-1.) {
		return textureLod(basin,(relative+vec2(.5))/grid.zw,0.).r;
	}
	return textureLod(elevation,(xz+4098.)/8196.,0.).r;
}
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 rel = CAMERA_POSITION_WORLD-base;
	float d = length(rel);
	float fade = smoothstep(69.,104.,d)*(1.-smoothstep(412.,668.,d));
	fade *= smoothstep(.023,.137,rel.y/max(d,.001));
	snow = base.x>=14336. || base.z>4096. ? 0. : max(smoothstep(2890.,3320.,-base.z),smoothstep(390.,535.,base.y));
	if (fade<.01) {
		VERTEX = base;
	} else {
		float species = INSTANCE_CUSTOM.r;
		float size = length(MODEL_MATRIX[0].xyz);
		float h = length(MODEL_MATRIX[1].xyz);
		float rad = (species<.5 || species>2.5 ? 3.94 : 5.4)*size;
		float along = rad+2.3*h*sunlight.z;
		vec2 across = vec2(sunlight.y,-sunlight.x);
		footprint = UV*2.-1.;
		vec2 xz = base.xz+rad*across*footprint.x+sunlight.xy*(1.16*along*footprint.y+3.7*h*sunlight.z);
		float y = ground(xz);
		float delta = abs(y-base.y);
		shade = fade*sunlight.w*(1.-smoothstep(2.2,6.3,delta));
		VERTEX = vec3(xz.x,y+.081+.00042*d,xz.y);
	}
}
void fragment(){
	float amount=length(footprint);
	float softness=1.-smoothstep(.015,.982,amount);
	ALBEDO=mix(vec3(.023,.036,.041),vec3(.072,.107,.161),snow);
	ALPHA=shade*softness*.57;
}
