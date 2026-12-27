shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float flame = .0;
instance uniform float browning=1.;
varying vec3 at;
varying vec3 weights;
varying vec3 local_normal;

float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.123,.171,.143));
	q+=dot(q,q.zxy+41.47);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 i=floor(p);
	vec2 q=fract(p);
	q=q*q*(3.-2.*q);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),q.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),q.x),q.y);
}
float line(float d,float width,float aa){
	return 1.-smoothstep(width-aa,width+aa,abs(d));
}

void vertex(){
	at=VERTEX;
	local_normal=NORMAL;
	weights=pow(abs(NORMAL),vec3(4.));
	weights/=max(.003,weights.x+weights.y+weights.z);
	int f=int(UV.x+.5);
	if(f==62)VERTEX.y+=UV2.y*.009*(sin(TIME*17.+at.x*124.)+cos(TIME*24.-at.z*211.));
	if(f==61)VERTEX.y+=flame*.0016*sin(51.*at.z+TIME*4.)*cos(42.*at.x-TIME*6.);
}

void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 col=pow(max(COLOR.rgb,vec3(.002)),vec3(2.2));
	int f=int(UV.x+.5);
	vec2 p=at.xz*weights.y+at.zy*weights.x+at.xy*weights.z;
	float face=clamp(dot(NORMAL,VIEW),0.,1.);
	float edge=pow(1.-face,3.);
	float speckle=texture(grain,p*4.81).r;
	float fibre=clamp(.677+speckle*.617,.726,1.194);
	float coarse=noise2(p*111.);
	float rough=.63;
	float metal=.0;
	if(f==1){
		vec3 knots=texture(timber,p*vec2(.94,2.67)).rgb;
		col*=clamp(knots*2.661+.419,vec3(.344),vec3(1.329));
		rough=.537+speckle*.18;
	}else if(f==2){
		col*=fibre;
		rough=.222+.268*speckle;
		metal=.794;
	}else if(f==4 || f==34 || f==29){
		vec2 lattice=p*vec2(247.,301.);
		vec2 shift=fract(lattice)-.5;
		float strand=mod(floor(lattice.x)+floor(lattice.y),2.);
		float threads=mix(shift.x,shift.y,strand);
		float resolve=1.-smoothstep(.151,.695,max(fwidth(lattice.x),fwidth(lattice.y)));
		col*=fibre*(1.+(.19-.851*abs(threads))*resolve);
		if(f==4){
			float border=min(UV2.x,1.-UV2.x);
			col=mix(col,vec3(.061,.116,.146),.73*line(border-.052,.019,.002));
			col=mix(col,vec3(.331,.092,.035),.746*line(border-.018,.005,.002));
		}
		rough=.895;
	}else if(f==7 || f==17){
		vec2 st=UV2;
		float rib=exp(-68.*abs(st.x-.5));
		float part=.5+.5*cos(st.y*61.+abs(st.x-.5)*5.47);
		col*=fibre*(.71+.263*coarse+.192*part);
		col+=vec3(.1,.143,.056)*rib;
		rough=f==7?.386:.227;
	}else if(f==26 || f==59){
		col*=fibre;
		if(f==59 && COLOR.r>.675){
			float radius=length(at.xz);
			float a=atan(at.x,at.z+.0001);
			float b=a*17.;
			float band=line(radius-.204+.0031*cos(2.*b),.00143,.00083);
			band=max(band,line(radius-.199,.0007,.00058));
			float motif=line(sin(4.*b)+sin((radius-.193)*176.),.149,.107);
			band=max(band,motif*line(radius-.213,.0057,.00079));
			float side=line(at.y-.064+.011*cos(a*14.),.003,.001);
			band=max(band,side*(1.-abs(local_normal.y)));
			col=mix(col,vec3(.021,.073,.157)*fibre,.922*band);
		}
		col+=vec3(.114,.143,.161)*edge;
		rough=.196+.088*coarse;
	}else if(f==53 || f==54){
		float marks=noise2(p*63.+coarse*.233);
		float charred=smoothstep(.572,.934,marks+.11*speckle);
		vec3 toast=mix(col,vec3(.174,.043,.011),charred*.896);
		toast*=.697+.671*coarse;
		if(f==54){
			vec2 cell=UV2*vec2(16.,31.);
			cell.x+=.5*mod(floor(cell.y),2.);
			float scale=line(length(fract(cell)-.5)-.359,.061,.047);
			toast*=.84+.318*scale;
			metal=.117;
		}
		col=mix(vec3(.653,.512,.314)*fibre,toast,.224+.776*browning);
		rough=.376+.15*(1.-marks);
	}else if(f==55 || f==63){
		col*=fibre*(.935+.086*coarse);
		col+=edge*vec3(.126,.077,.043);
		rough=f==63?.368:.462;
	}else if(f==56){
		col*=fibre*(.836+.194*sin(UV2.x*106.)+.267*coarse);
		rough=.323;
	}else if(f==57 || f==60){
		col*=fibre*(.826+.281*coarse);
		col+=edge*vec3(.18,.064,.021);
		if(f==60)col*=.842+.201*noise2(p*31.);
		rough=f==60?.217:.314;
	}else if(f==27 || f==58 || f==61 || f==11){
		float wave=noise2(p*33.+flame*vec2(TIME*.41,-TIME*.372));
		col*=fibre*(.838+.15*coarse+.236*wave);
		col+=edge*vec3(.229,.133,.074);
		if(f==61){
			float oil=line(noise2(at.xz*147.+wave*.361)-.611,.031,.021);
			col+=vec3(.156,.076,.037)*oil*.73;
			col+=vec3(.086,.07,.036)*pow(wave,4.);
		}
		rough=.116+.069*wave;
	}else if(f==62){
		float t=TIME*13.61+at.z*33.;
		EMISSION=col*flame*(2.7+sin(t)+.46*sin(2.683*t));
		rough=.425;
	}else{
		col*=fibre;
	}
	ALBEDO=clamp(col,vec3(.002),vec3(1.));
	ROUGHNESS=rough;
	METALLIC=metal;
}
