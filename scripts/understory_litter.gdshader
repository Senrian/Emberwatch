shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 tint;
varying vec3 upright;
void vertex(){
	vec3 center = MODEL_MATRIX[3].xyz;
	float size = 1.-smoothstep(18.,33.,distance(CAMERA_POSITION_WORLD,center));
	VERTEX = mix(center,VERTEX,size);
	tint = COLOR.rgb*(.69+.57*INSTANCE_CUSTOM.b)*(1.-climate.y*.35);
	tint = mix(tint,vec3(.41,.48,.56),INSTANCE_CUSTOM.g*.47);
	upright = NORMAL;
}
void fragment(){
	NORMAL = mat3(VIEW_MATRIX)*normalize(upright);
	float mask=1.;
	if(UV.x>.10){
		vec2 leaf=UV-vec2(UV.y>.62?.34:.326,UV.y>.62?.812:.461);
		float luma=texture(foliage,UV).g;
		mask=step(length(leaf/vec2(.074,.041)),1.)*step(.044,luma);
		ALBEDO=tint*clamp(.31+3.74*luma,.46,1.4);
	} else {
		ALBEDO=tint;
	}
	ALPHA=mask;
	ALPHA_SCISSOR_THRESHOLD=.45;
	ROUGHNESS = .91;
}
