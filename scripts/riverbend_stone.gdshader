shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D basin:filter_linear,repeat_disable;
uniform sampler2D mica:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lode:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D heath:source_color,filter_linear_mipmap,repeat_enable;
uniform bool economy=false;
uniform vec4 clearing;
uniform vec4 grid;
varying vec3 axis;
varying vec3 p;
varying vec3 base_color;
varying vec4 mantle;
void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	vec3 rel=VERTEX-center;
	float size=length(MODEL_MATRIX[0].xyz);
	vec4 f=textureLod(basin,(center.xz-grid.xy+.5)/grid.zw,0.);
	float reach=(.78+.32*INSTANCE_CUSTOM.w)*mix(42.,137.,smoothstep(.15,1.31,size))*(economy?.68:1.);
	float scale=1.-smoothstep(.77*reach,reach,distance(CAMERA_POSITION_WORLD,center));
	if(dot(clearing.zw,clearing.zw)>.1){
		vec2 r=center.xz-clearing.xy;
		vec2 q=vec2(dot(r,clearing.zw*vec2(1.,-1.)),dot(r,clearing.wz));
		scale*=smoothstep(4.26,6.26,max(abs(q.x),abs(q.y-.51)));
	}
	float corner=sin(VERTEX.x*7.13+VERTEX.z*6.13+INSTANCE_CUSTOM.r*27.);
	VERTEX=center+rel*(scale*(1.+.069*corner));
	axis=normalize(NORMAL+vec3(.046,.032,.053)*corner);
	p=VERTEX;
	base_color=mix(vec3(.52,.671,.75),vec3(1.07,.856,.69),INSTANCE_CUSTOM.r)*(.68+.52*INSTANCE_CUSTOM.z);
	float snow=clamp(INSTANCE_CUSTOM.y+climate.z*.79,.0,1.);
	float rise=clamp(.57+dot(normalize(rel+vec3(.00001)),vec3(.0,.54,.0)),.0,1.);
	mantle=vec4(VERTEX.y-f.z,rise,snow,INSTANCE_CUSTOM.w);
}
void fragment(){
	vec3 n=normalize(axis);
	// Use two oblique cuts through the scan to avoid stretched ribbons or
	// a hard transition where the flanks of a boulder meet the crown.
	vec2 a=(p.xz+p.y*vec2(.63,.92))*.467;
	vec2 b=(p.zy+p.x*vec2(-.88,.46))*.552;
	vec3 wall=texture(mica,b).rgb;
	vec3 cap=texture(mica,a).rgb;
	float top_weight=smoothstep(.19,.81,abs(n.y));
	vec3 stone=mix(wall,cap,top_weight);
	vec3 bloom=texture(heath,a*.37+mantle.w*.14).rgb;
	float green=smoothstep(.23,.56,bloom.g*1.84+.27*mantle.w)*top_weight*smoothstep(-.24,.48,mantle.x);
	float wet=max(climate.y,1.-smoothstep(-.062,.24,mantle.x+.1*stone.r));
	vec3 c=mix(stone*base_color,bloom*vec3(.41,.61,.34),green*.87);
	float stain=.77+.31*mantle.y;
	c*=stain*(1.-.53*wet);
	float ice=mantle.z*smoothstep(.46,.92,n.y+bloom.r*.27);
	ALBEDO=mix(c,vec3(.52,.596,.683)*(.632+stone.r),ice*.92);
	vec2 relief=texture(lode,a).rg*2.-1.;
	vec3 x=normalize(cross(n,vec3(.941,.322,.069)));
	n=normalize(n+(x*relief.x+cross(x,n)*relief.y)*.48);
	NORMAL=mat3(VIEW_MATRIX)*n;
	ROUGHNESS=.85-.61*wet+.039*green;
	SPECULAR=.17+.24*wet;
}
