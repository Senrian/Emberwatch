// Only a few public ponds have trees or bridges right on the banks.
// Sample the pre-existing atlas. A one-metre lookup stores the planted
// root and both scales. Reflections bend with the same water normals.
uniform sampler2DArray tree_atlas:source_color,repeat_disable,filter_linear_mipmap;
uniform sampler2D bank_roots:repeat_disable,filter_nearest;
uniform float willow_span=10.;
uniform float cedar_span=19.;
uniform bool near_bank=false;

vec4 tree_copy(vec3 point,vec3 ray,bool horizontal,float line_m,float start_m,int row_id){
	float shift=horizontal?ray.z:ray.x;
	float near_axis=horizontal?point.z:point.x;
	if(abs(shift)<.03)return vec4(.0);
	float reach=(line_m-near_axis)/shift;
	if(reach<.0||reach>189.)return vec4(.0);
	vec3 at=point+reach*ray;
	float u=(horizontal?at.x:at.z)-start_m;
	if(u<.0||u>=256.)return vec4(.0);
	vec4 root=texelFetch(bank_roots,ivec2(int(u),row_id),0);
	if(root.a<.01)return vec4(.0);
	float chart=row_id==5?cedar_span:willow_span;
	vec2 delta=root.xy-point.xz;
	vec2 course=normalize(ray.xz);
	float depth=dot(delta,course)/max(.031,length(ray.xz));
	float across=dot(delta,vec2(course.y,-course.x));
	vec2 uv=vec2(.5+across/(chart*root.b),.977-(.146+depth*ray.y)/(chart*root.a));
	if(uv.y<.0||uv.y>1.||abs(uv.x-.5)>.499)return vec4(.0);
	float layer=row_id==5?12.:15.;
	float lod=clamp(.913+.047*depth,.913,3.61);
	vec4 canopy=textureLod(tree_atlas,vec3(uv,layer),lod);
	float cover=smoothstep(.086,.493,canopy.a);
	return vec4(canopy.rgb*mix(.739,1.25,uv.y),cover);
}

vec4 bridge_copy(vec3 point,vec3 ray,vec2 center,float length_m){
	if(abs(ray.x)<.003)return vec4(.0);
	float near_x=center.x-sign(ray.x)*1.36;
	float reach=(near_x-point.x)/ray.x;
	if(reach<.0||reach>93.)return vec4(.0);
	float z=point.z+reach*ray.z;
	float u=(z-center.y)/length_m+.5;
	if(u<.0||u>1.)return vec4(.0);
	float level=.23+4.*u*(1.-u)*1.24;
	float y=.125+reach*ray.y-level;
	float deck=1.-smoothstep(.091,.123,abs(y+.079));
	float hand=1.-smoothstep(.037,.089,min(abs(y-.35),abs(y-.93)));
	float picket=1.-smoothstep(.049,.097,abs(fract(12.*u-.5)-.5)*length_m/12.);
	float cover=max(deck,max(hand,picket*step(-.12,y)*step(y,1.09)));
	vec3 grain=mix(vec3(.041,.021,.013),vec3(.16,.067,.036),hand*.57+deck*.27);
	return vec4(grain,cover);
}

vec4 bank_copy(vec3 point,vec3 ray,float district){
	vec4 tree=vec4(.0);
	vec4 rail=vec4(.0);
	if(district<2.5){
		tree=tree_copy(point,ray,true,ray.z<.0?1195.:1227.,4916.,ray.z<.0?0:1);
		rail=bridge_copy(point,ray,vec2(5002.,1211.),26.);
		if(rail.a<.1)rail=bridge_copy(point,ray,vec2(5047.,1211.),26.);
	}else if(district<3.5){
		bool east=point.x>5408.;
		tree=tree_copy(point,ray,false,east?5447.:5366.,2108.,east?2:3);
		if(east)rail=bridge_copy(point,ray,vec2(5484.,2152.),40.);
	}else{
		tree=tree_copy(point,ray,true,315.,6878.,4);
		if(tree.a<.1)tree=tree_copy(point,ray,false,6829.,132.,5);
	}
	vec3 shade=mix(tree.rgb,rail.rgb,rail.a);
	return vec4(shade,max(tree.a,rail.a));
}
