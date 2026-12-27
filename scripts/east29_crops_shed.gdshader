shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D boards : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D patina : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 n;
varying float h;
varying float part;
varying vec3 paint;
void vertex(){
	p=VERTEX;
	n=NORMAL;
	h=p.y-MODEL_MATRIX[3].y;
	part=COLOR.a;
	paint=COLOR.rgb;
}
void fragment(){
	vec3 up=normalize(n);
	vec2 uv=UV*vec2(.71,.497);
	vec3 surface=texture(patina,uv).rgb;
	vec3 marks=texture(boards,(p.xz+vec2(.471,1.18)*p.y)*.7).rgb;
	float damp=climate.y;
	float old=(.14+marks.r)*.23;
	vec3 c=paint;
	float rough=.67;
	if(part<.2){
		c*=.84+surface.g*.33;
		rough=.43;
		METALLIC=.51;
	}else if(part<.29){
		c*=.91+.527*marks.r;
		rough=.87;
	}else if(part<.53){
		float d=fract(UV.x*6.49);
		float seam=.76+.26*smoothstep(.063,.26,d)*(1.-smoothstep(.74,.93,d));
		float fine=1.-smoothstep(.037,.34,fwidth(UV.x));
		float runoff=smoothstep(.15,.386,marks.x)*max(.0,sin(17.39*UV.x));
		float erosion=1.-smoothstep(.014,.13,surface.g);
		erosion=clamp(erosion*.23+(1.-smoothstep(.04,.56,h))*.51+runoff*.137,.0,1.);
		c=mix(c*mix(1.,seam,fine),vec3(.214,.087,.035),erosion);
		rough=.49-.16*damp+old;
		METALLIC=.21;
	}else{
		c=mix(c,texture(boards,uv*vec2(.7,2.)).rgb,.76);
	}
	c*=.669+.293*smoothstep(.01,1.,h);
	vec3 normal=normalize(mat3(VIEW_MATRIX)*up);
	ALBEDO=c*(1.-damp*.22);
	ROUGHNESS=rough;
	NORMAL=dot(normal,VIEW)<.0?-normal:normal;
	SPECULAR=.32;
}
