shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D suit : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D thread_map : filter_linear_mipmap, repeat_enable;
uniform float hour = 12.0;
uniform vec2 precipitation = vec2(0.0);
varying vec3 part;
varying float facing;

void vertex(){
	part=VERTEX;
	facing=abs(NORMAL.y);
}
float stroke(float d,float width,float aa) {
	return 1.-smoothstep(width-aa,width+aa,abs(d));
}
float hand(vec2 st,float angle,float len,float size) {
	vec2 q=vec2(sin(angle),-cos(angle));
	vec2 hit=st-q*clamp(dot(st,q),-.115,len);
	return 1.-smoothstep(size,size+.042,length(hit));
}

void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 col=pow(max(COLOR.rgb,vec3(.003)),vec3(2.2));
	float rough=.824;
	float metal=.0;
	int finish=int(UV.x+.5);
	float rim=pow(clamp(1.-dot(NORMAL,VIEW),0.,1.),3.);
	// The olive panel of the suit atlas supplies dye mottling and wear.
	// The separate high-frequency weave stays in physical garment space.
	vec2 grain=vec2(part.x*facing+part.y*(1.-facing),part.z);
	vec2 patch=vec2(.369,.317)+vec2(grain.x*.624,.044*sin(16.81*grain.y));
	vec3 stain=texture(suit,patch).rgb;
	float mark=texture(thread_map,grain*5.72).r;
	float wear=.687+.621*mark;
	if(finish==25) {
		vec2 st=vec2(part.x,part.z-.036)/.0198;
		float r=length(st);
		float angle=atan(st.x,-st.y+.00001);
		float ticks=stroke(sin(30.*angle),.091,.065)*step(.831,r);
		float h=hand(st,hour*6.283185/12.,.492,.057);
		float m=hand(st,fract(hour)*6.283185,.743,.031);
		float s=hand(st,fract(hour*60.)*6.283185,.781,.012);
		col*=.89+.38*rim;
		col=mix(col,vec3(.734,.813,.667),max(max(ticks,h),m));
		col=mix(col,vec3(.888,.135,.034),max(s,1.-smoothstep(.057,.093,r)));
		col+=.19*rim;
		EMISSION=col*.215;
		metal=.221;
		rough=.142;
	} else if(finish==2){
		col*=wear;
		metal=.829;
		rough=.257+.139*(1.-mark);
	} else if(finish==8) {
		EMISSION=col*.428;
		rough=.331;
	} else if(finish==5){
		col*=.689+.466*mark+stain*.769;
		col+=.025*rim;
		rough=.425+.284*mark;
	} else {
		vec2 p=grain*vec2(467.,529.);
		float frequency=max(fwidth(p.x),fwidth(p.y));
		float threads=1.-smoothstep(.09,.638,frequency);
		float a=sin(p.x*6.283+p.y*1.657);
		float b=sin(p.y*6.283+p.x*1.961);
		float weave=a*b*.213+(a-b)*.082;
		if(finish==20){
			float rib=sin(p.x*3.1415926);
			weave+=rib*.174;
		}
		col*=clamp(stain*3.41+.652,vec3(.576),vec3(1.172));
		col*=wear*(1.+weave*threads);
		col+=col*rim*.417;
		rough=.838+.089*weave;
	}
	if(finish!=25 && finish!=8 && precipitation.x+precipitation.y>.006){
		// Rain mottles leather and darkens the cloth where it soaks in.
		// A few dry flakes stay on the upper folds in a snow shower.
		float damp=precipitation.x;
		float frost=precipitation.y;
		float upward=smoothstep(.16,.92,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y);
		vec2 uv=grain*8.17+vec2(.171,.659);
		float pooled=smoothstep(.43,.616,texture(thread_map,uv).r);
		float stain_wet=damp*mix(.685,1.,pooled);
		if(finish!=2)col*=1.-stain_wet*.293;
		rough=mix(rough,.28,stain_wet*(finish==5?.88:.45));
		vec2 field=grain*vec2(177.,141.);
		vec2 cell=floor(field);
		vec3 key=fract(cell.xyx*vec3(.107,.137,.311));
		key+=dot(key,key.zxy+33.3);
		vec2 jitter=fract((key.xy+key.yz)*key.z);
		float edge=length(fract(field)-jitter*.678-.161);
		float mask=1.-smoothstep(.068,.147,edge);
		float drops=mask*upward*step(.58,jitter.x)*damp;
		float snow=mask*upward*step(.35,jitter.x)*frost;
		col+=vec3(.085,.093,.116)*drops;
		col=mix(col,vec3(.682,.733,.81),snow*.817);
		rough=mix(rough,.142,drops);
	}
	ALBEDO=col;
	ROUGHNESS=rough;
	METALLIC=metal;
}