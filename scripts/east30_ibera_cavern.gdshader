shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D detail:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D mineral:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D dirt:source_color,filter_linear_mipmap,repeat_enable;
uniform float rain=.0;
varying vec3 p;
varying vec3 n;
varying float range_m;
float key(vec2 a){
	vec3 k=fract(a.xyx*vec3(.1071,.1133,.0891));
	k+=dot(k,k.yzx+26.61);
	return fract((k.x+k.y)*k.z);
}
float noise(vec2 a){
	vec2 i=floor(a);
	vec2 t=fract(a);
	t=t*t*(3.-2.*t);
	return mix(mix(key(i),key(i+vec2(1.,0.)),t.x),mix(key(i+vec2(.0,1.)),key(i+1.),t.x),t.y);
}
void vertex(){
	p=VERTEX;
	n=NORMAL;
	range_m=distance(p,CAMERA_POSITION_WORLD);
}
void fragment(){
	vec3 norm=normalize(n);
	vec3 weights=pow(abs(norm),vec3(4.));
	weights/=max(.001,dot(weights,vec3(1.)));
	vec3 q=p-vec3(-3648.,.0,6080.);
	float relief=noise((q.xz+vec2(.37,.83)*q.y)*.131);
	float grit=noise((q.xz+vec2(-.76,.49)*q.y)*.77);
	vec2 warp=vec2(.311*relief,.474*relief+.113*grit);
	vec2 ux=q.zy*.217+warp;
	vec2 uy=q.xz*.173+warp*.67;
	vec2 uz=q.xy*.197+warp*.891;
	vec3 shell=texture(stone,ux).rgb*weights.x+texture(stone,uy).rgb*weights.y+texture(stone,uz).rgb*weights.z;
	float along=q.y+.047*q.x-.083*q.z+.79*relief+.23*grit;
	float layers=along*.73+.29*sin(.311*q.x+.271*q.z);
	vec2 plane=vec2(.59*q.x+.41*q.z,layers);
	vec3 cap=texture(mineral,plane*.107+warp*.37).rgb;
	vec3 dust=texture(dirt,q.xz*.117+warp).rgb;
	float ledge=.5+.24*sin(layers)+.221*cos(2.417*layers)+.161*sin(layers*3.73);
	float gypsum=smoothstep(.617,.941,ledge+.19*grit);
	float cut=1.-smoothstep(.014,.239,abs(sin(layers*2.817+.39*cap.g)));
	cut*=1.-smoothstep(.29,1.3,fwidth(layers*2.817));
	vec3 limestone=mix(vec3(1.283,1.076,.836),vec3(1.931,1.019,.526),smoothstep(.163,.737,ledge));
	vec3 clay=mix(shell,cap,.231)*limestone;
	clay=mix(clay,clay*vec3(1.16,1.17,1.127)+vec3(.079,.09,.077),gypsum*.511);
	clay*=.737+.311*UV.x+.127*grit-.244*cut;
	// Iron seepage and salt efflorescence share the shape of the rock.
	float drip=noise((q.xz+.063*q.y)*vec2(1.14,.676));
	float stain=smoothstep(.49,.834,drip+.127*grit)*(1.-smoothstep(.36,.826,abs(norm.y)));
	clay=mix(clay,clay*vec3(.76,.519,.374),stain*.69);
	float summit=smoothstep(.616,.946,norm.y+.086*grit)*smoothstep(1.,8.,q.y);
	clay=mix(clay,dust*vec3(.843,.791,.629),summit*.693);
	float mist=1.-smoothstep(-7.93,-5.71,p.y+grit*.497);
	float foam=1.-smoothstep(.011,.237,abs(q.y+7.514-.119*grit));
	clay=mix(clay,clay*vec3(.411,.537,.361),.866*mist);
	clay+=foam*vec3(.061,.063,.051);
	float inside=1.-smoothstep(9.,13.,length((q.xz-vec2(14.,-.831))*vec2(.46,1.)));
	float shaft=1.-smoothstep(3.6,7.51,length(q.xz-vec2(17.,-2.)));
	float dark=inside*(1.-smoothstep(6.4,11.,q.y))*(1.-shaft);
	clay*=1.-.221*dark;
	clay*=.639+.364*UV.y;
	if(range_m<183.){
		vec2 dn_x=texture(detail,ux).rg-.5;
		vec2 dn_y=texture(detail,uy).rg-.5;
		vec2 dn_z=texture(detail,uz).rg-.5;
		vec3 bevel=vec3(.0,dn_x.y,dn_x.x)*weights.x+vec3(dn_y.x,.0,dn_y.y)*weights.y+vec3(dn_z,.0)*weights.z;
		norm=normalize(norm+bevel*1.36*(1.-smoothstep(39.,183.,range_m)));
	}
	vec3 local=normalize(mat3(VIEW_MATRIX)*norm);
	NORMAL=dot(local,VIEW)<.0?-local:local;
	float wet=max(mist,rain*(1.-.67*dark));
	ALBEDO=clay*(1.-.293*wet);
	ROUGHNESS=.814-.39*wet-.119*stain;
	SPECULAR=.241+.147*wet;
}
