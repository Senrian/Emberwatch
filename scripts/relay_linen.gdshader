shader_type spatial;
render_mode cull_disabled;
uniform sampler2D weave : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal,filter_linear_mipmap;
uniform vec4 cloth : source_color=vec4(.5,.5,.5,1.);
uniform vec4 trim : source_color=vec4(.7,.57,.4,1.);
uniform bool cold=false;
uniform int cut=0;
uniform float neck=1.47;
varying vec3 garment;
float stripe(float axis, float width){
	return 1.-smoothstep(width,width+max(fwidth(axis),.001),abs(axis));
}
void vertex(){
	garment=vec3(UV2.x,UV2.y,COLOR.r-.5);
	if(cold)VERTEX+=NORMAL*(.017*smoothstep(.802,.954,garment.y));
}
void fragment(){
	vec3 base=texture(weave,UV).rgb;
	float lum=max(.008,dot(base,vec3(.274,.618,.108)));
	float y=garment.y/neck;
	float x=garment.x;
	float a=abs(x);
	float front=smoothstep(-.02,.061,garment.z);
	float coat=smoothstep(.533,.603,y);
	float cuff=1.-smoothstep(.49,.566,a);
	vec3 wool=cloth.rgb;
	vec3 detail=trim.rgb;
	float sun=clamp(.37+1.12*sqrt(lum),.29,1.56);
	float thread=sin(garment.x*1157.)*sin(y*1226.);
	wool*=.985+thread*.044*(1.-smoothstep(.0008,.003,fwidth(y)));
	if(cut==0){
		// Check flannel, uneven warp and narrow secondary threads.
		float weft=step(.5,fract(y*19.34));
		float warp=step(.5,fract(x*12.93));
		wool*=.69+.22*weft+.29*warp;
		wool=mix(wool,detail,.21*max(stripe(fract(x*12.93)-.13,.034),stripe(fract(y*19.34)-.29,.021)));
	}else if(cut==1){
		// Faded indigo smock, two canvas suspenders, worn stitched hem.
		float bib=(1.-smoothstep(.129,.14,a))*front*step(.497,y)*(1.-smoothstep(.841,.844,y));
		float straps=stripe(a-.098-(y-.83)*.19,.012)*step(.82,y)*front;
		wool=mix(wool,detail,max(bib,straps));
		wool*=1.+.19*stripe(a-.124,.0028)*bib;
	}else if(cut==2){
		float band=max(stripe(y-.787,.016),stripe(y-.852,.006));
		wool=mix(wool,detail,band*.81);
	}else if(cut==3){
		float seams=stripe(fract(y*18.)-.5,.023);
		wool*=1.-seams*.33;
		wool=mix(wool,detail,smoothstep(.906,.917,y));
	}else if(cut==4){
		float vest=front*stripe(a-.125,.015)*step(.618,y);
		wool=mix(wool,detail,max(vest,stripe(y-.72,.016))*.9);
	}
	vec3 dyed=mix(base*vec3(.35,.43,.54)+vec3(.019,.024,.031),wool*sun,coat*cuff);
	float zip=stripe(x,.006)*step(.61,y)*front;
	if(cut!=1)dyed=mix(dyed,vec3(.018)+step(.55,fract(y*191.))*.057,zip);
	if(cut==2 || cut==3){
		float badge=stripe(x-.089,.029)*stripe(y-.862,.02)*front;
		dyed=mix(dyed,vec3(.73,.61,.429),badge);
		dyed*=1.-badge*.8*stripe(x-.089,.004);
	}
	ALBEDO=mix(base,dyed,smoothstep(.061,.167,y));
	NORMAL_MAP=texture(grain,UV).rgb;
	NORMAL_MAP_DEPTH=1.17;
	SPECULAR=.234;
	ROUGHNESS=.82;
}
