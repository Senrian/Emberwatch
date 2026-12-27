shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// UV.x selects a finish, UV.y a variation in that finish. UV2 follows
// the cut of a fish, leaf, hanging fabric or turned vessel. All colours
// come from the hand-built mesh, in sRGB byte space.
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oxide : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
instance uniform float phase = 0.0;
instance uniform float work = 0.0;
instance uniform float impact = 0.0;
varying vec3 local;
varying vec3 axis_weights;
varying float ripple;

float salt(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 q=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(salt(q),salt(q+vec2(1.,0.)),t.x),mix(salt(q+vec2(0.,1.)),salt(q+vec2(1.,1.)),t.x),t.y);
}

void vertex(){
	local=VERTEX;
	vec3 n=abs(NORMAL);
	axis_weights=pow(n,vec3(4.));
	axis_weights/=max(dot(axis_weights,vec3(1.0)),.001);
	float t=TIME*1.33+phase;
	float wind=sin(t+VERTEX.x*3.7+UV.y*1.62)*.6+sin(t*2.12+UV2.y*6.-VERTEX.x*1.7)*.25+sin(t*3.2+VERTEX.z*6.15)*.15;
	ripple=wind;
	int f=int(UV.x+.5);
	if(f==41 || f==42 || f==43){
		// A few short ballistic trails spring from the struck surface.
		// Quads are degenerate at rest. All vertices share one launch seed.
		float a=UV.y*2.39996+phase;
		float seed=fract(UV.y*.381966+phase*.073);
		float lift=.75+seed*.973;
		float speed=.27+.634*fract(UV.y*.727);
		float age=max(0.,1.-impact-.087*fract(UV.y*.213));
		float life=smoothstep(.0,.055,age)*(1.-smoothstep(.481+.251*seed,.888,age));
		float secs=age*.337;
		vec3 d=vec3(cos(a),0.,sin(a));
		float streak=(UV2.y-.5)*life*(f==41?.037:.01);
		float sec=max(0.,secs+streak);
		float h=lift*sec-4.905*sec*sec;
		VERTEX+=d*speed*sec+vec3(0.,h,0.);
		VERTEX+=(UV2.x-.5)*vec3(-d.z,.493,d.x)*life*(f==41?.0038:.0077);
		ripple=life;
	} else if(f==44) {
		// Each bee circles a different flower cluster. Wings pivot locally
		// and the whole insect hovers above its landing point.
		float a=UV.y*2.39996+phase;
		float h=t*.977+a;
		float lift=.034*sin(6.13*h)+.073*cos(h);
		VERTEX+=vec3(.139*sin(1.82*h),lift,.127*cos(2.414*h));
		if(COLOR.b>.58)VERTEX.y+=sin(TIME*89.+a)*.009*UV2.y;
	} else if(f==15 || f==17 || f==20 || f==21 || f==22) {
		float weight=smoothstep(.03,1.,UV2.y);
		float movement=weight*(f==17?.075:(f==20?.031:.087));
		VERTEX.z+=movement*wind;
		VERTEX.x+=movement*(.34*wind+.31*sin(t*.704+VERTEX.y*1.45));
		VERTEX.y+=movement*.148*abs(wind);
	} else if(f==23) {
		float flap=pow(UV2.y,4.)*sin(3.141593*UV2.x);
		VERTEX.y+=flap*.038*wind;
		VERTEX.z+=flap*.024*wind;
	} else if(f==48){
		float filled=smoothstep(.208,.33,work-UV.y);
		VERTEX.y-=(1.-filled)*.051;
		VERTEX.xz-=UV2*.316*(1.-filled);
	} else if(f==49){
		float flow=smoothstep(.208,.239,work-UV.y)*(1.-smoothstep(.304,.344,work-UV.y));
		if(flow<.001)VERTEX=vec3(0.);
		else{
			VERTEX.y+=.012*sin(UV2.y*3.14159)*sin(21.*TIME-UV2.y*4.);
			VERTEX.x+=.004*sin(UV2.y*3.14159);
			VERTEX.y=mix(.176,VERTEX.y,flow);
		}
	} else if(f==50){
		if(fract(work*2.)>.549 && fract(work*2.)<.95)VERTEX=vec3(0.);
	} else if(f==11) {
		VERTEX.y+=.0012*(.16+work)*sin(local.x*37.+t*2.)*sin(local.z*43.+t*3.);
	}
	if(f==46 && (fract(work*4.)<.092 || fract(work*4.)>.61))VERTEX=vec3(0.);
	if(f==47 && work*4.>.092+UV.y)VERTEX=vec3(0.);
	float milestone=(UV.x-float(f))/.375;
	if(milestone>.001 && work+.0004<milestone){
		VERTEX=vec3(0.);
	}
}
// Resist motifs are drawn in folds. Ring stitches, eight petal faces,
// dashes, wavy point borders and a lighter bath at each hem.
float stroke(float x,float w,float aa){
	return 1.-smoothstep(w-aa,w+aa,abs(x));
}
float bloom(vec2 p,float aa,float petals){
	float r=length(p);
	float theta=atan(p.y,p.x+.00001);
	float lobes=cos(theta*petals);
	float a=.724+.154*lobes-.077*cos(2.*theta*petals);
	float line=stroke(r-a,.058,aa);
	line=max(line,stroke(r-.267-.056*lobes,.041,aa));
	line=max(line,stroke(sin(theta*petals*.5)*r,.043,aa)*(1.-smoothstep(.115,.17,abs(r-.48))));
	return max(line,1.-smoothstep(.061-aa,.061+aa,r));
}
float dye(vec2 st,float seed) {
	vec2 p=st;
	p.y*=1.58;
	p+=vec2(noise2(p*36.+seed),noise2(p*32.+seed*2.))*.009-.0045;
	p+=vec2(.006*sin(9.*p.y+seed),.005*sin(7.*p.x-.4*seed));
	float aa=max(fwidth(st.x)*.63,.00023);
	vec2 offset=p-vec2(.5,.76);
	float r=length(offset);
	float angle=atan(offset.y,offset.x+.00001);
	float border=min(min(st.x,1.-st.x),min(p.y,1.58-p.y));
	float dots=sin(angle*56.);
	float central=bloom(offset/.226,aa/.226,8.);
	central=max(central,stroke(r-.292,.008,aa));
	central=max(central,stroke(r-.258-.013*sin(24.*angle),.006,aa));
	central=max(central,stroke(r-.319,.012,aa)*smoothstep(-.26,.83,dots));
	central=max(central,stroke(r-.345,.003,aa));
	float m=seed<.5?6.:8.;
	vec2 stepper=p*vec2(m,m);
	stepper.x+=.5*mod(floor(stepper.y),2.);
	vec2 mini=fract(stepper)-.5;
	float tiny=bloom(mini/.366,aa*m/.366,5.+mod(seed,3.));
	float floral=mod(seed,3.)>.89?mix(central,tiny,smoothstep(.351,.363,r)):tiny;
	floral*=smoothstep(.044,.06,border);
	floral=max(floral,stroke(border-.039,.005,aa));
	floral=max(floral,stroke(border-.012,.0027,aa));
	floral=max(floral,stroke(border-.026,.006,aa)*smoothstep(.07,.89,sin((p.x+p.y)*183.)));
	return floral*(.75+.24*noise2(p*136.));
}

void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 col=pow(max(COLOR.rgb,vec3(.002)),vec3(2.2));
	float rough=.76;
	float metallic=0.;
	vec2 st=UV2;
	int f=int(UV.x+.5);
	float variant=UV.y;
	float close=1.-smoothstep(8.,19.,length(VERTEX));
	vec2 p=local.xy*axis_weights.z+local.zy*axis_weights.x+local.xz*axis_weights.y;
	vec3 speckle=texture(grain,p*2.76).rgb;
	float fibre=clamp(.76+speckle.r*.417,.8,1.12);
	if(f==41 || f==42 || f==43){
		if(f==41)EMISSION=mix(vec3(.922,.151,.011),vec3(4.98,2.073,.368),ripple);
		rough=f==42?.54:.281;
	} else if(f==44) {
		col*=fibre;
		rough=.596;
	} else if(f==1) {
		vec3 knots=texture(wood,vec2(p.x*.72,p.y*2.4)).rgb;
		col*=clamp(vec3(.48)+knots*2.65,vec3(.48),vec3(1.38));
		rough=.69;
	} else if(f==2 || f==14) {
		vec3 stains=texture(oxide,p*1.88).rgb;
		float wear=clamp(dot(stains,vec3(3.,1.,1.)),.03,1.);
		col*=mix(.68,1.19,wear)*fibre;
		metallic=.82-.12*wear;
		rough=.27+.21*(1.-wear);
		if(f==14){
			vec3 heat=vec3(1.,.23,.033)*(.91+.23*ripple+work*.57);
			EMISSION=heat*(.58+.65*wear);
			col=mix(col,vec3(.93,.31,.083),.61);
		}
	} else if(f==3 || f==9 || f==11 || f==26 || f==48 || f==49 || f==50) {
		float glint=pow(1.-max(dot(NORMAL,VIEW),0.),3.);
		col*=fibre;
		col+=glint*(f==9?.365:.136);
		rough=f==3?.34:(f==26?.25:.145);
		metallic=f==9?.443:.119;
		if(f==11) col+=.012*(1.+ripple);
	} else if(f==4 || f==5 || f==10 || f==13) {
		col*=fibre;
		rough=f==5?.62:.876;
	} else if(f==6 || f==12) {
		col*=.645+speckle.r*.587+speckle.b*.176;
		rough=.843;
	} else if(f==7) {
		col*=fibre*mix(.685,1.12,smoothstep(.0,.673,st.y));
		rough=.61;
	} else if(f==8) {
		EMISSION=col*(1.38+.16*ripple+.433*work);
		rough=.36;
	} else if(f==15 || f==20 || f==21 || f==22 || f==23 || f==28 || f==38){
		float nap=sin(st.x*933.)*cos(st.y*1537.);
		float hem=min(min(st.x,1.-st.x),min(st.y,1.-st.y));
		float stitch=stroke(hem-.016,.0014,max(.00053,fwidth(hem)))*(.61+.39*sin((st.x+st.y)*411.));
		col*=.612+.53*speckle.r+.133*speckle.b+.087*nap*close;
		if(f==15 || f==28) {
			// Indigo is darker where the cloth was only just lifted.
			float bath=.74+.46*smoothstep(.17,.88,st.y)+.09*sin(31.*st.y+variant);
			col*=bath;
			if(close>.001)col=mix(col,vec3(.91,.891,.764)*fibre,dye(st,variant)*close);
			if(f==28 && variant>11.5) {
				float absorbed=smoothstep(.0,.184,st.y+work*1.1-.53+.036*sin(st.x*22.));
				col=mix(vec3(.665,.377,.279)*fibre,col,.341+.659*absorbed);
			}
		} else if(f==23) {
			float edge=smoothstep(.829,.86,st.y);
			float selvedge=stroke(st.y-.853,.009,max(.002,fwidth(st.y)));
			float panel=fract(st.x*9.);
			col*=.893+.086*sin(6.283*panel)+.15*ripple;
			if(variant>.5 && variant<1.5)col=mix(col,vec3(.716,.604,.382)*fibre,.84*step(.5,fract(st.x*4.5)));
			col=mix(col,vec3(.76,.636,.401),selvedge*.72+.206*edge);
			col*=1.-.247*stroke(panel-.03,.018,.007);
		} else if(f==21 || f==38) {
			float printline=stroke(st.x-.122,.033,.018)+stroke(st.x-.878,.033,.018);
			float spangle=bloom((st-.5)*vec2(2.93,4.72),.015,6.);
			col=mix(col,vec3(.84,.72,.51),max(printline,spangle)*.876);
			if(f==38) {
				vec2 line=st*vec2(3.,12.);
				float score=abs(fract(line.y+line.x*.27)-.5)*4.;
				float ink=step(score,.446)*step(abs(st.x-.5),.228);
				col=mix(col,vec3(.023,.015,.031),ink*.66);
			}
		} else if(f==20) {
			col*=1.-.087*abs(sin(st.y*90.)*sin(st.x*55.));
		}
		col=mix(col,vec3(.789,.723,.573),stitch*.42*close);
		rough=.887;
	} else if(f==16) {
		vec2 cell=st*vec2(13.,23.);
		cell.x+=.5*mod(floor(cell.y),2.);
		float arc=length((fract(cell)-.5)*vec2(1.34,.97));
		float shine=stroke(arc-.383,.109,.056);
		col*=.78+shine*.28*close+speckle.r*.286;
		metallic=.37+.16*shine;
		rough=.328;
	} else if(f==17) {
		float side=min(st.x,1.-st.x);
		float rib=exp(-236.*abs(st.x-.5));
		float channel=sin(st.x*58.+st.y*3.6)+sin(65.*st.x+4.*sin(11.*st.y));
		col*=.72+speckle.r*.421+.09*channel+ripple*.117;
		col+=vec3(.058,.076,.023)*rib;
		col=mix(col,vec3(.578,.632,.332),.83*(1.-smoothstep(.005,.053,side)));
		rough=.423;
	} else if(f==18) {
		float mesh=.83+.115*abs(sin(st.x*113.))+speckle.b*.071;
		col*=mesh;
		rough=.793;
	} else if(f==19) {
		float line=abs(st.x-.5);
		float bone=pow(max(0.,cos(95.*st.y+10.6*line+sin(7.*st.y))),4.);
		col=mix(col,vec3(.895,.656,.362),(.219+.297*bone*close)*fibre);
		col=mix(col,vec3(.51,.128,.052),.56*(1.-smoothstep(.017,.096,line)));
		col+=vec3(.17,.146,.128)*(1.-smoothstep(.37,.486,.876-line));
		rough=.441;
	} else if(f==25 || f==32){
		float rr=length(local.xz);
		float lathe=.156*pow(abs(cos(461.*rr)),7.);
		float lathe2=.073*sin(1280.*rr);
		col*=fibre*(.93+close*(lathe+lathe2));
		if(f==32) col+=vec3(.038,.065,.103)*pow(1.-max(dot(NORMAL,VIEW),0.),3.);
		metallic=f==32?.32:.64;
		rough=.426;
	} else if(f==27){
		// The thick tint deepens near a curved glass edge.
		float viewdot=clamp(dot(NORMAL,VIEW),0.,1.);
		float meniscus=smoothstep(.231,.64,st.y);
		float reflected=pow(1.-viewdot,3.);
		col*=fibre*(.595+.373*viewdot+.14*meniscus);
		col+=vec3(.178,.046,.004)*viewdot*viewdot;
		col+=vec3(.267,.231,.145)*reflected;
		metallic=.132;
		rough=.153+.082*speckle.r;
	} else if(f==29 || f==34 || f==35) {
		vec2 lattice=p*(f==29?173.:(f==34?467.:92.));
		vec2 r=fract(lattice)-.5;
		float row=step(mod(floor(lattice.x)+floor(lattice.y),2.),.5);
		float w=mix(r.x,r.y,row);
		float af=1.-smoothstep(.182,.617,max(fwidth(lattice.x),fwidth(lattice.y)));
		col*=fibre*(1.+af*(.25-abs(w)*1.05));
		rough=.862;
	} else if(f==30) {
		vec2 g=local.xy*vec2(77.,77.);
		vec2 v=vec2(1.0,1.73205);
		vec2 a=mod(g,v)-v*.5;
		vec2 b=mod(g+v*.5,v)-v*.5;
		vec2 cell=dot(a,a)<dot(b,b)?a:b;
		vec2 q=abs(cell);
		float h=max(dot(q,vec2(.5,.86603)),q.x);
		float comb=smoothstep(.33,.495,h);
		float chance=salt(floor(2.*(g-cell)));
		vec3 amber=mix(vec3(.285,.077,.005),vec3(.84,.328,.021),chance);
		vec3 wax=vec3(.95,.704,.294);
		float filled=.388+.164*sin(g.x*.283)+.133*sin(g.y*.52);
		float cap=step(chance,filled*(1.-work*.698));
		col=mix(mix(amber,wax,cap*.775),wax,comb*.903)*fibre;
		rough=.348+.206*comb+.167*cap;
	} else if(f==31 || f==36 || f==46 || f==47) {
		float edge=pow(1.-max(dot(NORMAL,VIEW),0.),2.);
		vec2 crack=local.xy+local.yz*.61;
		float lines=stroke(noise2(crack*44.)-.5,.018,.017);
		float ridge=sin(local.y*657.+st.x*.268)*.066;
		vec3 pale=vec3(.554,.861,.981);
		col=mix(col,pale,edge*.715+.091*lines+.091*speckle.r);
		if(f==36)col+=vec3(ridge,.88*ridge,.76*ridge);
		col*=.905+speckle.r*.231;
		rough=f==36?mix(.427,.114,work):.239;
		metallic=.392;
		if(variant>.1 && (f==31 || f==36))EMISSION=vec3(.982,.594,.26)*(.068+work*.626);
	} else if(f==33) {
		col*=fibre*(.915+.166*noise2(st*49.));
		rough=.426;
	} else if(f==37) {
		float lit=smoothstep(.41,.892,work);
		col=mix(vec3(.298,.238,.182),col,lit);
		EMISSION=col*lit*(1.91+.336*ripple);
		rough=.432;
	} else if(f==40) {
		vec2 weave=st*vec2(8.,9.);
		vec2 rhomb=abs(fract(weave)-.5);
		float diamond=rhomb.x+rhomb.y;
		float aa=max(.001,fwidth(diamond)*.52);
		float pattern=stroke(diamond-.348,.048,aa);
		pattern=max(pattern,stroke(diamond-.125,.051,aa));
		float border=min(min(st.x,1.-st.x),min(st.y,1.-st.y));
		float hem=stroke(border-.061,.006,max(.0008,fwidth(border)));
		hem=max(hem,stroke(border-.021,.005,max(.0008,fwidth(border))));
		float band=1.-smoothstep(.022,.038,abs(st.y-.829));
		float twist=1.-smoothstep(.036,.048,abs(st.y-.836-.018*cos(st.x*158.)));
		pattern*=mix(.27,.945,smoothstep(.26,.52,st.y));
		float nap=sin(local.x*853.)*sin(local.y*761.);
		col*=.816+.09*nap*close+.172*speckle.r;
		col=mix(col,vec3(.285,.056,.027),band*.56);
		col=mix(col,vec3(.76,.581,.329)*fibre,max(max(pattern,hem),twist*.719));
		rough=.892;
	} else if(f==51){
		vec2 q=(st-.5)*vec2(3.47,1.);
		float aa=clamp(fwidth(q.y),.004,.081);
		vec3 ink=vec3(.327,.095,.026);
		if(variant>1.5)ink=vec3(.038,.153,.121);
		if(variant>2.5)ink=vec3(.062,.097,.196);
		if(variant>3.5)ink=vec3(.214,.116,.035);
		if(variant>4.5)ink=vec3(.105,.184,.089);
		float band=stroke(abs(q.y)-.431,.017,aa);
		band=max(band,stroke(abs(q.y)-.387,.007,aa));
		band=max(band,stroke(length(q)-.312,.016,aa));
		float motif=.0;
		if(variant<1.5){
			vec2 b=abs(q);
			motif=stroke(max(b.x,dot(b,vec2(.5,.866)))-.188,.034,aa);
		} else if(variant<2.5){
			vec2 b=abs(q);
			motif=1.-smoothstep(.061-aa,.061+aa,min(b.x,b.y)+max(.0,max(b.x,b.y)-.15));
		} else if(variant<3.5){
			motif=bloom(q/.242,aa*3.,6.);
		} else {
			vec2 leaf=q*mat2(vec2(.796,.605),vec2(-.605,.796));
			motif=1.-smoothstep(.155-aa,.17+aa,length(leaf*vec2(1.,2.333)));
			motif=max(motif,stroke(leaf.y,.014,aa)*step(abs(leaf.x),.214));
		}
		float dash=step(.501,abs(q.x))*step(abs(q.x),1.146+.158*cos(17.*q.y));
		dash*=step(abs(q.y),.286)*step(.16,sin(55.*q.y));
		dash*=step(.168,salt(floor(q*vec2(19.,8.))));
		col=mix(col,ink,.859*max(max(band,dash),motif)*close)*fibre;
		rough=.842;
	} else if(f==52){
		vec2 patch=st*vec2(13.,17.);
		patch.x+=.5*mod(floor(patch.y),2.);
		vec2 hex=abs(fract(patch)-.5);
		float wall=max(hex.x,dot(hex,vec2(.5,.866)));
		float aa=max(.004,fwidth(hex.x));
		float comb=stroke(wall-.392,.021,aa);
		float edge=min(st.x,1.-st.x);
		float selvedge=stroke(edge-.062,.009,max(.0009,fwidth(edge)));
		selvedge=max(selvedge,stroke(edge-.027,.004,.001));
		float repeat=fract(st.x*7.)-.5;
		float braid=stroke(st.y-.811-.014*sin(57.*st.x),.009,.002);
		float petal=bloom(vec2(repeat,st.y-.9)*vec2(3.79,22.),.061,6.);
		float nap=sin(local.x*882.)*cos((local.y+local.z)*631.);
		col*=fibre*(.94+.073*nap*close);
		col=mix(col,vec3(.252,.126,.033)*fibre,.233*comb);
		col=mix(col,vec3(.098,.178,.164),.737*max(max(braid,selvedge),petal));
		rough=.883;
	} else if(f==39) {
		float grit=noise2(p*194.);
		col*=.858+.231*grit;
		col=mix(col,vec3(.163,.07,.012),.376*step(abs(sin(st.y*34.)),.462));
		rough=.852;
	}
	ALBEDO=max(vec3(.0008),col);
	ROUGHNESS=rough;
	METALLIC=metallic;
}
