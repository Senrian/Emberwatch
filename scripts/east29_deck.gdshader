shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tar:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bump:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec2 datum;
uniform vec2 axis;
uniform float width;
uniform float interval;
uniform float wet;
varying vec3 point;
float stroke(float x,float half_w,float aa){return 1.-smoothstep(half_w-aa,half_w+aa,abs(x));}
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 q=point.xz-datum;
	vec2 p=vec2(dot(q,vec2(axis.y,-axis.x)),dot(q,axis));
	float r=abs(p.x);
	float aa=clamp(max(fwidth(p.x),fwidth(p.y))*.47,.01,.31);
	vec3 tex=texture(tar,p*.141).rgb;
	vec3 col=mix(vec3(dot(tex,vec3(.24,.64,.12))),tex,.11)*.62+vec3(.023,.029,.036);
	float visible=1.-smoothstep(58.,233.,distance(point,CAMERA_POSITION_WORLD));
	float pair=stroke(r-.132,.072,aa);
	float w=width>15.?6.86:(width>12.5?4.12:3.76);
	float white=stroke(r-w,.078,aa);
	if(width>15.)white=max(white,stroke(r-3.5,.068,aa)*step(7.5,mod(p.y,12.)));
	if(width>12.5 && width<15.){
		float cycle=step(w+.135,r)*step(r,width*.5-.85);
		col=mix(col,vec3(.29,.051,.035)*(.85+tex.r),cycle);
		white=max(white,stroke(r-width*.5+.89,.056,aa));
	}
	float wear=clamp(.55+tex.r*2.,.48,.93);
	col=mix(col,vec3(.722,.463,.036),pair*visible*wear);
	col=mix(col,vec3(.757,.73,.66),white*visible*wear);
	col*=.74+.44*smoothstep(-.03,1.32,width*.5-r);
	float seam=stroke(mod(p.y+interval*.5,interval)-interval*.5,.118,aa)*visible;
	col=mix(col,vec3(.044,.05,.054),seam);
	float film=wet*smoothstep(.04,.137,tex.g);
	ALBEDO=col*(1.-.29*wet-.17*film);
	ROUGHNESS=mix(.81-.21*wet,.144,film)-.21*seam;
	SPECULAR=.23+.162*wet;
	NORMAL_MAP=texture(bump,p*.141).rgb;
	NORMAL_MAP_DEPTH=visible*(.67-.52*film);
}
