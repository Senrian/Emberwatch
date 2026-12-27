shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One opaque pass for nearby printed matter, street fixtures and service
// equipment. Lettering is a compressed, single-channel sheet of phrases.
uniform sampler2D lettering : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D metal_age : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap;
uniform float darkness : hint_range(.0,1.)=.0;
varying flat float technique;
varying vec3 body;
varying vec3 local_pos;
varying flat float parcel;

float roll(vec2 p){
	vec3 b=fract(vec3(p.xyx)*vec3(.1031,.1273,.1197));
	b+=dot(b,b.zxy+33.36);
	return fract((b.x+b.z)*b.y);
}
float hoop(float x,float radius,float h,float blur){
	return 1.-smoothstep(max(.0,h-blur),h+blur,abs(x-radius));
}
float round_field(vec2 p,float radius,float blur){
	return 1.-smoothstep(radius-blur,radius+blur,length(p));
}
float line_mask(float x,float blur){
	return smoothstep(.0,blur,x)*(1.-smoothstep(1.-blur,1.,x));
}

vec3 blades(vec2 p,float blur,vec3 dull){
	vec2 xy=(p-.5)*vec2(1.247,1.);
	float r=length(xy);
	float angle=atan(xy.y,xy.x+.000001);
	float theta=angle+.778*r;
	float running=step(.324,parcel);
	float rotation_phase=parcel*6.28318+running*TIME*(9.714+7.421*parcel);
	float sweep=.5+.5*cos((theta+rotation_phase)*3.);
	float vane=smoothstep(.43-.219*running,.491+.221*running,sweep)*smoothstep(.07,.114,r);
	float detail=1.-smoothstep(.014,.061,blur);
	vec3 gap=mix(vec3(.019,.026,.024),vec3(.091,.119,.113)*(.77+.33*sweep),vane);
	float ring=hoop(fract(r*15.),.5,.087,blur*12.);
	float bars=hoop(sin(angle*6.)*r,.0,.008,blur);
	float hub=round_field(xy,.087,blur);
	float grille=max(hub,mix(.233,max(ring,bars),detail));
	vec3 fan=mix(gap,dull*.73,grille);
	fan=mix(fan,vec3(.094,.091,.079),hoop(r,.393,.013,blur));
	fan=mix(fan,dull*.812,hoop(r,.411,.013,blur));
	float outer=round_field(xy,.427,blur);
	float stain=(1.-smoothstep(.019,.097,abs(abs(xy.x)-.227)))*smoothstep(.267,.529,xy.y);
	float dust=clamp(stain*(.327+.639*parcel),.0,.922);
	vec3 cabinet=mix(dull,vec3(.281,.145,.064),dust*.45);
	return mix(cabinet,fan,outer);
}

vec3 plate_illustration(vec2 uv,vec3 base,int style,float blur){
	// Illustrations stay on the menus. Curved bowls, chopsticks, food and
	// teacups on the actual tables are separate geometry.
	vec2 p=uv-.5;
	float r=length(p);
	float theta=atan(p.y,p.x+.000001);
	float aa=max(.002,blur);
	float grain=roll(floor(p*122.));
	vec3 line=vec3(.176,.102,.046);
	vec3 porcelain=vec3(.857,.761,.558);
	vec3 rgb=mix(base,vec3(.436,.234,.093),round_field(p-vec2(.013,.027),.443,aa));
	rgb=mix(rgb,porcelain,round_field(p,.439,aa));
	rgb=mix(rgb,vec3(.107,.229,.282),hoop(r,.406,.012,aa));
	rgb=mix(rgb,line,hoop(r,.388,.004,aa));
	float inside=round_field(p,.364,aa);
	vec3 dish=porcelain*.831;
	if(style==24){
		dish=vec3(.361,.122,.043)*(.893+.178*grain);
		float coil=sin(174.*r+3.*theta+2.1*sin(theta*6.));
		dish=mix(dish,vec3(.817,.551,.215),smoothstep(-.221,.191,coil)*.839);
		vec2 egg=p-vec2(-.092,.131);
		dish=mix(dish,vec3(.973,.898,.681),round_field(egg,.142,aa));
		dish=mix(dish,vec3(.922,.318,.029),round_field(egg+vec2(.009,.023),.079,aa));
		float greens=round_field((p-vec2(.173,-.087))*vec2(1.,1.437),.169,aa);
		dish=mix(dish,mix(vec3(.095,.221,.041),vec3(.344,.477,.121),grain),greens);
		float stem=hoop(p.x-p.y*.332,.181,.013,aa);
		dish=mix(dish,vec3(.582,.621,.214),stem*greens);
	}else if(style==25){
		dish=vec3(.49,.291,.118);
		dish*=1.-.267*smoothstep(.91,.996,fract(p.y*32.));
		float sector=fract(theta*.95492965+.5)-.5;
		vec2 fold=vec2(r-.231,sector*r);
		if(r<.122){fold=p*1.219;}
		float rim=length(fold);
		float petal=atan(fold.y,fold.x+.000001);
		float seam=.5+.5*cos(11.*petal+rim*17.);
		float bun=1.-smoothstep(.108-aa,.108+aa,rim+.003*seam);
		dish=mix(dish,vec3(.976,.782,.494)*(.817+.147*seam+.079*grain),bun);
		dish=mix(dish,line,round_field(fold,.012,aa));
	}else if(style==26){
		dish=vec3(.229,.367,.084)*(.682+.331*grain);
		for(int j=0;j<4;j++){
			vec2 a=vec2(cos(float(j)*1.57),sin(float(j)*1.57))*.183;
			vec2 fruit=p-a;
			float circle=round_field(fruit,.147,aa);
			float shine=round_field(fruit+vec2(.033,.044),.063,aa);
			vec3 pulp=mix(vec3(.724,.051,.016),vec3(.933,.396,.025),mod(float(j),2.));
			pulp*=.74+.26*grain+.37*shine;
			dish=mix(dish,pulp,circle);
		}
	}else{
		dish=vec3(.641,.452,.264);
		float coffee=round_field(p,.276,aa);
		dish=mix(dish,vec3(.301,.087,.021)*(.781+.192*grain),coffee);
		float rose=.139+.067*cos(3.*theta+4.*r);
		dish=mix(dish,vec3(.957,.814,.592),hoop(r,rose,.031,aa));
		dish=mix(dish,vec3(.961,.834,.614),hoop(r,rose*.64,.012,aa));
		dish=mix(dish,porcelain,hoop(r,.279,.027,aa));
	}
	return mix(rgb,dish,inside);
}

void vertex(){
	technique=round(COLOR.a*32.);
	body=pow(max(COLOR.rgb,vec3(.001)),vec3(2.041));
	local_pos=VERTEX;
	parcel=roll(floor(MODEL_MATRIX[3].xz*1.123));
	if(technique==11.){
		// All four corners recover the same local unit centre, even when
		// a condenser has been mounted on a rear or side facade.
		vec3 centre=VERTEX-vec3(NORMAL.z,.0,-NORMAL.x)*((UV.x-.5)*.537);
		centre.y+=(UV.y-.5)*.427;
		vec2 equipment=vec2(centre.x+centre.z*.94,centre.y);
		parcel=roll(floor(equipment*4.311+.174)+parcel);
	}
}

void fragment(){
	int mode=int(technique);
	vec2 p=UV;
	float aa=clamp(length(fwidth(UV))*.437,.0001,.173);
	float detail=1.-smoothstep(9.,38.,length(VERTEX));
	float fleck=roll(floor(p*151.));
	vec3 c=body;
	vec3 glow=vec3(.0);
	float metal=.0;
	float rough=.734;
	vec2 relief=vec2(.0);
	if(mode==0 || mode==1 || mode==14){
		vec2 space=local_pos.xy+local_pos.zy*vec2(.671,.163)+parcel;
		vec3 worn=texture(metal_age,space*vec2(.523,.249)).rgb;
		float rust=clamp((worn.r-worn.g)*3.715,.0,.673);
		float soil=1.-smoothstep(.0,.897,local_pos.y);
		c*=.894+.224*worn+.057*fleck;
		c=mix(c,vec3(.116,.077,.031),rust*(.181+.371*soil));
		rough=.373+.229*soil+.292*rust;
		metal=mode==1?.0:.416;
		relief=(worn.rg-.451)*.198;
	}else if(mode==2||mode==17){
		vec3 grain=texture(timber,p*vec2(.611,.864)).rgb;
		c*=.652+grain*1.187;
		relief=(grain.rg-.441)*.231;
		rough=.492+.198*fleck;
	}else if(mode==3||mode==4){
		c*=.958+.084*fleck;
		rough=.739;
	}else if(mode==5){
		float stitch=sin(p.y*673.713)*sin(p.x*731.13);
		c*=.947+.111*fleck+.073*stitch*detail;
		rough=.872;
		relief=vec2(.12,-.09)*stitch;
	}else if(mode==6||mode==16){
		c*=.916+.083*fleck;
		rough=mode==6?.272:.493;
		relief=vec2(.061,-.04)*(fleck-.49);
	}else if(mode==7){
		c*=.873;
		glow=c*(.731+1.081*darkness);
		rough=.281;
	}else if(mode==8 || mode==9 || mode==10 || mode==22){
		float fill=texture(lettering,p).r;
		// Turn a tiny title back into the panel colour before a mip sample
		// can read the ink of an adjoining sign.
		float coverage=length(fwidth(p)*vec2(1536.,1024.));
		fill*=1.-smoothstep(6.,16.,coverage);
		vec3 dye=mode==9?vec3(.029,.036,.026):vec3(.984,.901,.731);
		c=mix(body,dye,fill);
		if(mode==10||mode==22){
			glow=c*(.041+.363*darkness)+fill*dye*(.174+.724*darkness);
		}
		rough=.568;
	}else if(mode==11){
		c=blades(p,aa,body);
		metal=.237;
		rough=.492;
	}else if(mode==12){
		float rib=hoop(fract(p.y*31.),.5,.068,31.*aa);
		float spine=hoop(fract(p.x*18.),.5,.047,18.*aa);
		float light=1.-smoothstep(.073,.31,abs(p.y));
		float thread=mix(.182,max(rib,spine),1.-smoothstep(.019,.081,aa));
		c*=.827+.121*fleck-.41*thread;
		c*=mix(vec3(.812,.711,.556),vec3(1.07,1.,.947),light);
		glow=c*(.157+.834*light)*(.381+1.409*darkness);
		rough=.779;
		relief=vec2(.147*spine,.139*rib);
	}else if(mode==15){
		vec2 cell=fract(p*vec2(8.,11.));
		float cut=hoop(cell.y,.5,.227,aa*6.)*line_mask(cell.x,.22);
		c*=1.-.83*cut;
		relief=vec2(.0,cut*.233);
		metal=.273;
	}else if(mode==20){
		vec2 cell=p-.5;
		float edge=smoothstep(.286,.5,abs(cell.x));
		float seal=smoothstep(.426,.471,abs(cell.y));
		float curve=hoop(cell.y+.116*sin(4.283*cell.x),.164,.061,aa);
		c=mix(c,vec3(.966,.782,.371),curve);
		c*=1.-.321*edge-.214*seal;
		relief=vec2(sign(cell.x)*edge*.342,.167*seal);
		rough=.273;
	}else if(mode==21){
		vec2 groove=fract(p*vec2(33.,5.));
		float zig=hoop(groove.x+.286*abs(groove.y-.5),.511,.097,aa*13.);
		float inner=hoop(groove.y,.5,.117,aa*4.);
		c*=1.-max(.443*zig,.239*inner);
		relief=vec2(zig*.421,inner*.217);
		rough=.783;
	}else if(mode>=24&&mode<=27){
		c=plate_illustration(UV,body,mode,clamp(aa,.002,.058));
		rough=.731;
	}else if(mode==29){
		float dash=step(.511,roll(vec2(floor(p.x*61.),.741)));
		c=mix(c,vec3(.071,.053,.042),dash*smoothstep(.0,.02,p.y));
	}
	ALBEDO=c;
	EMISSION=glow;
	METALLIC=metal;
	ROUGHNESS=rough;
	NORMAL_MAP=vec3(.5+.5*relief*detail,1.);
}
