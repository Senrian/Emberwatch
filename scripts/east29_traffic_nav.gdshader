shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
// Heading-up 13-inch dashboard map. The atlas and signed road distance
// texture are shared with the world, with no additional viewport.
uniform sampler2D atlas : source_color, repeat_disable, filter_linear;
uniform sampler2D track : repeat_disable, filter_linear;
uniform sampler2D mountain : repeat_disable, filter_linear;
uniform sampler2D island : repeat_disable, filter_linear;
uniform sampler2D old_roads : repeat_disable, filter_linear;
uniform sampler2D relief : source_color, repeat_disable, filter_linear_mipmap;
uniform bool bound = false;
uniform int spans = 0;
uniform vec4 bridges[40];
uniform vec4 pose = vec4(7008.,1440.,1.,0.);
uniform float scale_m = 385.;
uniform vec4 legs[14];
uniform vec2 destination = vec2(-32000.);
uniform float brightness = 1.;
float distance_to_segment(vec2 p,vec2 a,vec2 b){
	vec2 d=b-a;
	float u=clamp(dot(p-a,d)/max(.01,dot(d,d)),.0,1.);
	return distance(p,a+u*d);
}
float ink(float d,float thick,float aa){
	return 1.-smoothstep(thick-aa,thick+aa,d);
}
void fragment(){
	vec2 uv=UV*vec2(1.697,1.);
	vec2 q=uv-vec2(.496,.554);
	vec2 f=pose.zw;
	vec2 p=pose.xy+vec2(-f.y,f.x)*q.x*scale_m-f*q.y*scale_m;
	vec2 screen=p-vec2(7008.,1440.);
	vec2 lattice=round(screen/vec2(112.,96.));
	vec2 local=abs(screen-lattice*vec2(112.,96.));
	float aa=clamp(fwidth(p.x)*.524,1.,11.);
	vec2 land_uv=(p+vec2(.0,1024.))/(vec2(textureSize(atlas,0))*8.);
	vec3 base=texture(atlas,land_uv).rgb;
	if(bound)base=texture(relief,(p+4096.)/vec2(18432.,11264.)).rgb;
	vec3 c=vec3(.011,.042,.054)+base*vec3(.19,.156,.123);
	float road=texture(track,(p+vec2(2.,1026.))/(vec2(textureSize(track,0))*4.)).r*63.75;
	if(p.x<=4096. && p.y<4096.){
		road=texture(old_roads,(p+4098.)/8196.).r*63.75;
	}else if(p.x<.0 && p.y>4096.){
		vec2 lines=texture(island,(p+vec2(4098.,-4094.))/vec2(4100.,3076.)).rg*255.;
		road=lines.g>64.?abs(lines.r-128.)*.125:63.75;
	}else if(p.y < -1024.){
		vec2 lines=texture(mountain,(p+vec2(-4094.,4098.))/vec2(10244.,3076.)).rg*255.;
		road=lines.g>64.?abs(lines.r-128.)*.125:63.75;
	}
	for(int i=0;i<spans;i++){
		vec4 span=bridges[i];
		road=min(road,distance_to_segment(p,span.xy,span.zw));
	}
	if(abs(screen.x)<676. && abs(screen.y)<581.){
		vec2 width=vec2(1.)+2.6*(1.-step(vec2(.5),mod(abs(lattice),vec2(3.))));
		road=min(local.x-width.x,local.y-width.y)+3.3;
		c*=.659;
	}
	float route=15000.;
	for(int i=0;i<14;i++){
		vec4 leg=legs[i];
		if (all(equal(leg.xy,leg.zw))) break;
		route=min(route,distance_to_segment(p,leg.xy,leg.zw));
	}
	c=mix(c,vec3(.257,.359,.369),ink(road,4.8,aa));
	c=mix(c,vec3(.063,.93,.571),ink(route,5.7,aa));
	c=mix(c,vec3(.949,.418,.056),ink(distance(p,destination),17.,aa));
	float arrow=max(abs(q.x)*.987+q.y*.465-.029,max(-q.y-.086,q.y-.048-.574*abs(q.x)));
	c=mix(c,vec3(.01,.061,.086),ink(arrow,.022,.009));
	c=mix(c,vec3(.216,.825,1.),ink(arrow,.008,.009));
	if(uv.x>.992){
		c=vec3(.005,.026,.033);
		if(uv.x<1.005)c=vec3(.085,.264,.268);
		if(abs(uv.y-.366)<.006)c=vec3(.078,.169,.181);
	}
	if(UV.y>.961)c=vec3(.013,.15,.144);
	ALBEDO=c*brightness;
}
