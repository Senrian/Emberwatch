shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/riparian_swing.gdshaderinc"
varying float bronze;
varying float fade;
varying float close;
varying vec3 leaf_normal;
void vertex() {
	vec3 base=MODEL_MATRIX[3].xyz;
	float dist=distance(CAMERA_POSITION_WORLD,base);
	float a=seed_at(base.zx);
	bronze=smoothstep(.42,.933,a)*.63+.18*smoothstep(73.,146.,base.y);
	close=1.-smoothstep(5.,26.,dist);
	fade=1.-smoothstep(tree_range*2.17+a*23.,tree_range*2.63+a*23.,dist);
	float tremor=sin(dot(VERTEX,vec3(2.3,.91,.24))-6.4*TIME+COLOR.r*7.2);
	VERTEX+=windward(VERTEX,base,COLOR.b,TIME);
	VERTEX=shore_contact(VERTEX,base,COLOR.b,TIME);
	VERTEX=trim_shoot(VERTEX,base);
	VERTEX+=(.008+.012*climate.x)*tremor*NORMAL*COLOR.a;
	leaf_normal=normalize(NORMAL+vec3(.0,.14,.04)*tremor);
}
void fragment(){
	if(fade<1. && threshold(FRAGCOORD.xy)>fade)discard;
	float pigment=clamp(.68*COLOR.r+bronze+.08*UV.y,.0,1.);
	vec3 base=mix(vec3(.039,.092,.024),vec3(.127,.178,.043),smoothstep(.0,.68,pigment));
	base=mix(base,vec3(.312,.169,.028),smoothstep(.62,1.13,pigment));
	float wax=smoothstep(.22,.77,-leaf_normal.y);
	base=mix(base,vec3(.129,.174,.098),wax*.56);
	float width=abs(UV.x-.5);
	float midrib=1.-smoothstep(.012,.036+fwidth(width),width);
	float veins=UV.y*13.7-width*1.86+.12*sin(UV.y*19.2);
	float rib=1.-smoothstep(.021,.09+fwidth(veins),abs(fract(veins)-.5));
	float detail=1.-smoothstep(.061,.67,fwidth(veins));
	vec2 grain_cell=UV*vec2(6.3,21.7)+COLOR.rg*9.7;
	float knot=seed_at(floor(grain_cell));
	float speck=(1.-smoothstep(.067,.37,length(fract(grain_cell)-.5)))*smoothstep(.81,.97,knot);
	float fade_tip=smoothstep(.59,.98,UV.y);
	float oxide=clamp(.61*fade_tip*COLOR.r+.84*speck*detail,.0,1.);
	base=mix(base,vec3(.197,.077,.014),oxide*close);
	base*=1.+close*(.31*midrib+.17*rib*detail-.23*width+.123*(knot-.5)*detail);
	base*=.36+.64*COLOR.g*COLOR.g;
	vec3 n=mat3(VIEW_MATRIX)*normalize(leaf_normal);
	NORMAL=dot(n,VIEW)<.0 ? -n:n;
	ALBEDO=base*(1.-.24*climate.y);
	ROUGHNESS=.72-.18*climate.y;
	SPECULAR=.22;
	BACKLIGHT=base*(.37+.37*COLOR.g);
}
