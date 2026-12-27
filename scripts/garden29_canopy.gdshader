shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
#include "res://scripts/garden29_colors.gdshaderinc"

uniform sampler2D foliage: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool blossom=false;
varying vec3 surface;
varying vec3 normal_world;
varying float tone;
varying float shade;

void vertex() {
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 rel=VERTEX-root;
	surface=VERTEX;
	float age=INSTANCE_CUSTOM.r;
	float tip=1.-UV.y;
	float season=sin(dot(surface,vec3(1.3,.98,1.12)));
	float light=sin(dot(surface,vec3(.297,.734,-.91)));
	normal_world=normalize(NORMAL+vec3(.0,.31,.0));
	VERTEX.xz+=wood_motion(VERTEX,root,TIME);
	float ripple=sin(dot(surface,vec3(1.23,1.87,.82))-TIME*(3.84+age));
	VERTEX+=vec3(ripple,ripple*.51,.45*ripple)*tip*(.026+.038*climate.x);
	float outer=clamp(.31*length(rel.xz)+.07*rel.y,.14,1.);
	tone=age+.095*season+.097*light-.21*(1.-outer);
	if(blossom)tone=.35+.26*outer+.15*light+.11*season;
	shade=mix(.49,1.12,outer)*(.88+.29*seed_at(root.zx));
}

void fragment() {
	vec4 leaf=texture(foliage,UV);
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=.38;
	vec3 n=normalize(normal_world);
	NORMAL=mat3(VIEW_MATRIX)*n;
	float t=tone+.11*(1.-UV.y)+.22*(COLOR.r-.56);
	float luma=dot(leaf.rgb,vec3(.23,.69,.08));
	float detail=clamp(.37+2.96*luma,.34,1.31);
	vec3 dye=blossom?pear(t):acer(t);
	float green=smoothstep(.019,.22,leaf.g-leaf.r*.437);
	vec3 c=mix(vec3(.042,.023,.012),dye,green*.87+.13);
	c*=detail*shade*(.43+.79*COLOR.r)*(1.-.18*climate.y);
	ALBEDO=c;
	ROUGHNESS=.91-.16*climate.y;
	BACKLIGHT=c*(.39+.24*(1.-UV.y));
}
