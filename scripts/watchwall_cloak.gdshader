shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
instance uniform float unit=.0;

float edge(float d,float width) {
	float a=clamp(fwidth(d),.0002,.025);
	return 1.-smoothstep(width,width+a,abs(d));
}

void fragment() {
	vec3 p=vec3(UV,UV2.x);
	float side=abs(p.x);
	int id=int(floor(UV2.y+.5));
	vec2 nap=vec2(p.x+.72*p.z,p.y-.49*p.z)+vec2(.834,.066)*unit;
	vec3 fiber=texture(grain,nap*1.361).rgb;
	float scuff=(texture(grain,nap*4.731).b-.34);
	float weather=(fiber.b-.345);
	float tag=step(.5,mod(unit,2.));
	vec3 wool=mix(vec3(.104,.128,.103),vec3(.089,.125,.156),tag);
	vec3 leather=vec3(.095,.05,.024);
	vec3 metal=vec3(.116,.123,.115);
	vec3 dark=vec3(.031,.034,.032);
	vec3 brass=vec3(.246,.149,.067);
	vec3 red=mix(vec3(.238,.041,.017),vec3(.285,.124,.029),tag);
	vec3 cream=vec3(.426,.318,.202);
	vec3 albedo=dark;
	float m=.04;
	float rough=.843;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	if(id==0) {
		albedo=wool*(.826+.348*smoothstep(.274,.429,fiber.b));
		// Stitched cuff, pressed trouser seam and windproof jacket.
		float seams=max(edge(side-.198,.002)*step(p.y,1.277),edge(p.y-.435,.014));
		albedo=mix(albedo,dark,seams*.457);
	} else if(id==1) {
		albedo=mix(metal,wool,.65)*.537;
		m=.316;
		rough=.674;
		if(p.y>1.787){
			float band=edge(p.y-2.016+.069*p.z,.012);
			albedo=mix(albedo,cream,band*.836);
			albedo=mix(albedo,red,edge(p.x,.021)*smoothstep(1.998,2.013,p.y));
		}
	} else if(id==2) {
		albedo=leather;
		rough=.658;
	} else if(id==3 || id==4) {
		albedo=(id==3)?metal:brass;
		rough=.439;
		m=.721;
	} else if(id==5) {
		float y=p.y-.027*sin(14.*p.x);
		albedo=mix(wool*.427,dark,.382*smoothstep(.375,.51,fiber.b));
		float webbing=edge(fract(y*16.3)-.5,.14);
		albedo*=1.+.43*webbing;
		float zip=edge(p.x,.0032);
		albedo=mix(albedo,brass,zip);
	} else if(id==6) {
		// Belt buckle and secured cartridge loops.
		albedo=mix(leather,brass,step(1.411,p.y));
		m=.471;
	} else if(id==7 || id==8 || id==10) {
		albedo=mix(dark,leather,.463);
		rough=.612;
		float trim=max(edge(p.y-.313,.008),edge(p.y-.237,.007));
		albedo=mix(albedo,leather,trim);
		float slush=1.-smoothstep(.01,.075,p.y+weather*.053);
		albedo=mix(albedo,vec3(.421,.454,.447),slush*.379);
	} else if(id==9) {
		float sky=smoothstep(1.886,1.943,p.y-.317*p.x);
		albedo=mix(vec3(.012,.025,.031),vec3(.048,.116,.14),sky)+vec3(.281,.382,.376)*rim;
		albedo+=vec3(.184,.221,.236)*edge(p.y-.01*p.x-1.937,.0013);
		m=.684;
		rough=.172;
	} else if(id==11) {
		float height=p.y+.087*p.x-.031*sin(p.z*11.);
		// Warm knitted cowl, doubled hems and herringbone weave.
		albedo=red;
		float stripe=max(edge(height-1.715,.006),edge(height-1.731,.002));
		albedo=mix(albedo,cream,stripe*.711);
		float yarn=sin(p.y*1314.+3.*sin((p.x+.341*p.z)*897.));
		albedo*=1.+yarn*.134*(1.-smoothstep(.001,.004,fwidth(p.y)));
	} else if(id==12) {
		float st=abs((p.x-.139)*.787+(p.y-1.414)*.618);
		albedo=mix(leather,dark,edge(st-.018,.0016));
		albedo=mix(albedo,brass,edge(p.y-.113*p.x-1.541,.016));
	}
	if((id==0 || id==1 || id==2) && side>.231 && p.y<1.76 && p.y>1.326) {
		float along=.6235*(side-.288)-.782*(p.y-1.615);
		float trim=edge(along,.053);
		float rimline=max(edge(abs(along)-.043,.0041),edge(along,.008));
		albedo=mix(albedo,mix(red,cream,rimline),trim);
		m*=1.-trim;
	}
	ALBEDO=albedo*max(.41,1.+weather*.783+scuff*.468);
	ROUGHNESS=clamp(rough+weather*.143,.112,.982);
	METALLIC=m;
	// Low-angle snow bounce colours the shadow beneath a raised visor.
	EMISSION=albedo*(.057+.083*rim);
}
