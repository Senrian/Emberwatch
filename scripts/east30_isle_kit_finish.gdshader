shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// All tilework, chalk and sea-worn roofs live in one shared surface.
// Mesh UVs use metres on architecture and repeats on small decorative bands.
uniform sampler2D stucco : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D masonry : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D steel : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap;
uniform float dark : hint_range(0.,1.)=.0;
uniform float bearing=.0;
varying flat float finish_id;
varying vec3 paint;
varying vec3 local_pt;

float seed_at(vec2 p){
	vec3 bits=fract(vec3(p.xyx)*vec3(.1361,.1721,.1249));
	bits+=dot(bits,bits.yzx+31.718);
	return fract((bits.x+bits.z)*bits.y);
}

float weather(vec2 p){
	vec2 id=floor(p);
	vec2 q=fract(p);
	q=q*q*(3.-2.*q);
	return mix(mix(seed_at(id),seed_at(id+vec2(1.,0.)),q.x),
	           mix(seed_at(id+vec2(0.,1.)),seed_at(id+vec2(1.)),q.x),q.y);
}

float stroke(float v,float width,float blur){
	return 1.-smoothstep(max(.0,width-blur),width+blur,abs(v));
}

float quatrefoil(vec2 q,float blur){
	float d=length(q);
	float a=atan(q.y,q.x+.000001);
	float petals=.5+.5*cos(4.*a);
	float edge=.174+.142*pow(petals,.641);
	float petal=1.-smoothstep(edge-blur,edge+blur,d);
	float cuts=stroke(d-.225,.033,blur)*petals;
	return max(petal*(.853-.699*cuts),max(stroke(d-edge-.051,.011,blur),stroke(d-.426,.016,blur)));
}

vec3 tile_motif(vec2 cell,vec3 pigment,int style,float blur){
	vec2 q=cell-.5;
	vec2 symmetry=abs(q);
	vec2 corner=symmetry-vec2(.5);
	float radius=length(q);
	float ornament=quatrefoil(q,blur);
	float curling=stroke(length(corner)-.222,.019,blur);
	float gilt=stroke(radius-.072,.048,blur);
	if(style==12){
		float chevron=symmetry.x+symmetry.y;
		ornament=max(stroke(chevron-.438,.037,blur),stroke(chevron-.354,.011,blur));
		ornament=max(ornament,.867*quatrefoil(q*1.623,blur));
		curling=max(stroke(chevron-.644,.037,blur),quatrefoil(corner*1.927,blur));
		gilt=max(gilt,stroke(chevron-.719,.019,blur));
	}
	vec3 ivory=vec3(.931,.883,.737);
	vec3 glaze=mix(ivory,pigment,max(ornament,curling));
	glaze=mix(glaze,vec3(.788,.382,.053),gilt);
	return mix(glaze,mix(pigment,ivory,.534),smoothstep(.017,.078,blur));
}

void vertex(){
	finish_id=round(COLOR.a*16.);
	paint=pow(clamp(COLOR.rgb,vec3(.001),vec3(1.)),vec3(2.037));
	local_pt=VERTEX;
	// Shared axle centre in local mill space. The complete wheel turns on
	// one opaque surface. No scripts or nodes per spoke.
	if(finish_id==14.){
		float a=-TIME*.20943951;
		mat2 wheel=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.yz=vec2(2.763,-.514)+wheel*(VERTEX.yz-vec2(2.763,-.514));
		NORMAL.yz=wheel*NORMAL.yz;
	}
}

void fragment(){
	int technique=int(finish_id);
	vec2 p=UV;
	float aa=clamp(.369*length(fwidth(p)),.0006,.074);
	float detail=1.-smoothstep(.012,.047,aa);
	vec3 colour=paint;
	vec3 glow=vec3(.0);
	float metal=.0;
	float rough=.773;
	vec2 relief=vec2(.0);
	float grit=weather(p*25.931);
	float stain=weather(p*vec2(2.317,.943));
	float splash=1.-smoothstep(.061,1.117,local_pt.y-.221*stain);
	if(technique==0||technique==1){
		vec3 lime=texture(stucco,p*.536).rgb;
		float runs=weather(p*vec2(17.931,.341)+grit*.211);
		float fleck=smoothstep(.638,.823,mix(grit,stain,.538));
		colour*=.792+.396*lime+.143*stain;
		colour=mix(colour,vec3(.293,.224,.137),.211*runs*stain+.293*splash);
		colour*=1.-.287*fleck;
		relief=(lime.rg-.482)*.219;
		if(technique==1){
			vec2 course=p*vec2(1.917,3.483);
			course.x+=.5*mod(floor(course.y),2.);
			float rock=seed_at(floor(course));
			vec2 seam=fract(course)-.5;
			vec2 ramp=smoothstep(vec2(.408),vec2(.489),abs(seam)+.027*(grit-.5));
			float joint=max(ramp.x,ramp.y)*detail;
			vec3 stone=texture(masonry,p*.664).rgb;
			colour*=.667+.282*rock+.487*stone;
			colour=mix(colour,colour*.398,joint);
			relief+=ramp*sign(seam)*.496;
		}
	}else if(technique==10||technique==2){
		vec2 cell=p*vec2(4.351,3.591);
		float hump=cos(cell.x*6.283185);
		cell.y+=.077*hump+.031*(grit-.5);
		vec2 k=fract(cell)-.5;
		float overlap=stroke(abs(k.y)-.5,.061,aa*3.8);
		float seam=stroke(abs(k.x)-.5,.027,aa*4.2);
		float tile=seed_at(floor(cell));
		vec3 soil=texture(masonry,p*.612).rgb;
		colour*=.612+.271*tile+.446*soil+.216*hump*detail;
		colour*=1.-max(.546*overlap,.411*seam)*detail;
		colour=mix(colour,vec3(.176,.173,.066),.441*smoothstep(.629,.783,.587*grit+.413*stain));
		rough=.634+.162*tile;
		relief=vec2(-.628*sin(cell.x*6.283185),.324*overlap);
	}else if(technique==11||technique==12||technique==3){
		// Cobalt and ochre hand-painted rosettes. Motifs and joints use
		// independent scales, so four ceramic tiles can carry one bloom.
		vec2 motif=p*(technique==3?1.:1.767);
		vec2 cell=motif*2.;
		vec2 q=fract(cell)-.5;
		vec2 rim=smoothstep(vec2(.449),vec2(.493),abs(q));
		float grout=max(rim.x,rim.y);
		float glaze=.814+.171*seed_at(floor(cell))+.126*grit;
		vec3 pigment=mix(colour,colour*.462,.467*stain);
		vec3 tile=tile_motif(fract(motif+.008*(grit-.5)),pigment,technique,aa*1.86);
		colour=mix(tile*glaze,vec3(.184,.159,.121),grout*detail);
		colour*=1.-.312*splash;
		relief=rim*sign(q)*.451+q*.073+vec2(.067,-.071)*(grit-.511);
		rough=.177+.123*stain+.361*grout;
	}else if(technique==13){
		// Small irregular black-and-ivory paving setts, laid as wave bands.
		vec2 grid=p*8.94;
		grid.x+=mod(floor(grid.y),2.)*.5;
		vec2 q=fract(grid)-.5;
		float chip=seed_at(floor(grid));
		float crest=sin(p.y*4.461+.934*sin(p.x*3.015));
		float ink=smoothstep(.163,.254,crest);
		float joint=smoothstep(.391,.487,max(abs(q.x),abs(q.y))+.111*(grit-.5));
		colour=mix(colour,vec3(.043,.051,.039),ink*.934)*(.762+.271*chip+.117*grit);
		colour*=1.-.531*joint*detail;
		relief=sign(q)*joint*.269;
	}else if(technique==4){
		vec2 q=p-.5;
		float radius=length(q);
		float angle=atan(q.y,q.x+.000001);
		float ray=angle*2.546;
		float layer=radius*11.481-.637*cos(angle*8.);
		float lead=max(stroke(fract(layer)-.5,.063,aa*4.),stroke(fract(ray)-.5,.057,aa*3.));
		float tone=seed_at(floor(vec2(ray,layer)));
		vec3 glass=mix(vec3(.081,.179,.301),vec3(.673,.213,.049),step(.622,tone));
		glass=mix(glass,vec3(.437,.082,.088),step(.881,tone));
		glass=mix(glass,vec3(.168,.471,.379),1.-step(.272,tone));
		glass=mix(glass,vec3(.893,.631,.147),quatrefoil(q*1.663,aa)*.746);
		colour=mix(glass,vec3(.011,.014,.012),lead);
		glow=colour*(.531+dark);
		rough=.152;
	}else if(technique==5||technique==8){
		vec2 thread=step(vec2(.5),fract(p*16.197));
		colour=mix(colour,vec3(.936,.884,.691),mix(.394,.431*(thread.x+thread.y),detail));
		colour*=.786+.342*weather(p*157.);
		relief=vec2(.073,-.073)*(grit-.5);
		rough=.897;
	}else if(technique==6){
		vec3 patina=texture(steel,p*.539).rgb;
		colour*=.792+.457*patina;
		colour=mix(colour,vec3(.036,.211,.146),.621*stain);
		metal=.457;
		rough=.441+.166*grit;
	}else if(technique==7||technique==14){
		vec3 grain=texture(wood,p*vec2(.341,.486)).rgb;
		float joint=stroke(fract(p.x*4.144),.036,aa*4.126);
		colour*=.674+.992*grain+.162*stain;
		colour*=1.-.314*splash-.391*joint*detail;
		relief=(grain.rg-.461)*.321;
		rough=.533+.143*stain;
	}else if(technique==15){
		float pulse=pow(max(.0,dot(normalize(local_pt.xz+vec2(.0,1.637)),vec2(-sin(bearing),-cos(bearing)))),14.);
		float lens=.692+.308*cos(local_pt.y*83.317);
		colour*=lens;
		glow=colour*(.52+dark*(1.2+9.41*pulse));
		rough=.123;
	}
	ALBEDO=colour;
	ROUGHNESS=rough;
	METALLIC=metal;
	NORMAL_MAP=vec3(.5+.5*detail*relief,1.);
	EMISSION=glow;
}
