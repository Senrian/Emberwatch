shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley;
uniform sampler2D beds : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D face : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D scree : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bed_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D face_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float wetness;
uniform float wave_clock;
varying vec3 p;
varying vec3 axis;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
}
void fragment(){
	vec3 n=normalize(axis);
	vec3 tri=pow(abs(n),vec3(3.4));
	tri/=max(.0001,dot(tri,vec3(1.)));
	float height=p.y-.066*(p.x-1574.)+1.43*sin(p.x*.11);
	vec2 front_uv=vec2(p.x,-height)*vec2(.062,.084);
	vec2 edge=vec2(p.z,-height)*vec2(.061,.084);
	vec2 plane_uv=p.xz*.131;
	vec3 strata=texture(beds,front_uv).rgb*tri.z+texture(beds,edge).rgb*tri.x;
	strata+=texture(face,plane_uv).rgb*tri.y;
	vec2 moss_uv=vec2(p.x-p.z*.36,p.z*.72-p.y)*.024;
	vec3 moss=texture(scree,moss_uv).rgb;
	vec3 slab=texture(face,vec2(p.x-p.z*.34,-height+p.z*.42)*.298).rgb;
	float gray=dot(strata,vec3(.212,.716,.072));
	vec3 rock=mix(strata,vec3(gray),.57)*vec3(.902,.98,1.21);
	rock*=.37+slab*vec3(2.76,3.53,4.03);
	rock*=mix(vec3(.64,.72,.78),vec3(1.17,1.07,.92),UV.y);
	float growth=smoothstep(.19,.91,n.y*.74+UV2.x*.33+.52*moss.g-.18)*smoothstep(-5.,8.,p.y);
	rock=mix(rock,moss*vec3(.78,.92,.77),growth*.76);
	float occlusion=1.-.54*UV.x;
	float wash=.31*sin(.61*wave_clock+p.x*.22)+.25*sin(.61*p.x+1.2*p.z);
	float splash=1.-smoothstep(-7.84,-6.3,p.y+wash-slab.r);
	float stained=1.-smoothstep(-7.1,-3.74,p.y+.3*sin(p.x*.48)+moss.r);
	rock*=mix(vec3(1.),vec3(.43,.51,.46),stained*.87);
	float wet=max(wetness*.86,splash);
	ALBEDO=rock*occlusion*(1.-.35*wet);
	ROUGHNESS=.89-.43*wet;
	SPECULAR=.143+.124*wet;
	if(distance(p,CAMERA_POSITION_WORLD)<260.){
		vec2 a=texture(bed_normal,front_uv).rg*2.-1.;
		vec2 b=texture(face_normal,plane_uv).rg*2.-1.;
		vec3 relief=vec3(a.x,-a.y,.0)*tri.z+vec3(b.x,.0,-b.y)*tri.y+vec3(.0,-a.y,a.x)*tri.x;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*relief*.77);
	}
}
