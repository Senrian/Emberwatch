shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Homemade food, weathered timber, glazed stoneware, cane and engraved metal
// use one opaque draw. Quantised COLOR.a indexes the finish only.
uniform sampler2D chalk_words : repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D walnut : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D oxidised : source_color,repeat_enable,filter_linear_mipmap;
varying flat float method;
varying vec3 tint;
varying vec3 metric;
varying flat float summer;

float grain(vec2 p){
	vec3 h=fract(vec3(p.xyx)*vec3(.1047,.1317,.1023));
	h+=dot(h,h.zxy+31.719);
	return fract((h.x+h.z)*h.y);
}

float edge_band(float a,float b,float w,float aa){
	return 1.-smoothstep(max(.0,w-aa),w+aa,abs(a-b));
}

vec3 biscuit(vec2 p,vec3 base,float detail){
	// Flour settled in fine cracks, with flecks of exposed toasted crust.
	vec2 q=p*vec2(87.,69.);
	float sand=grain(floor(q));
	float crumbs=grain(floor(q*2.7));
	float crack=smoothstep(.871,.949,sand);
	float powder=smoothstep(.571,.928,crumbs);
	vec3 colour=mix(base,base*vec3(.417,.265,.108),.831*detail*crack);
	return mix(colour,vec3(.813,.653,.397),powder*.314*detail);
}

void vertex(){
	method=floor(COLOR.a*32.+.5);
	tint=pow(max(COLOR.rgb,vec3(.001)),vec3(2.063));
	metric=VERTEX;
	summer=grain(MODEL_MATRIX[3].xz);
}

void fragment(){
	int mode=int(method);
	float distance_fade=1.-smoothstep(4.,24.,length(VERTEX));
	float aa=clamp(.45*length(fwidth(UV)),.0002,.061);
	vec2 place=metric.xy+vec2(.389,.547)*metric.z+summer;
	float texel=grain(floor(place*427.517));
	float pore=grain(floor(place*149.));
	vec3 body=tint;
	vec3 glow=vec3(.0);
	vec2 grain_dir=vec2(.0);
	float rough=.636;
	float metallic=.0;
	float grazing=1.-abs(dot(VIEW,NORMAL));
	if(mode==1 || mode==0){
		vec3 patina=texture(oxidised,place*vec2(1.183,.691)).rgb;
		float age=clamp(1.88*(patina.r-patina.b),.0,.68);
		float damp=1.-smoothstep(.021,.197,metric.y);
		body*=.913+.211*patina.g-.223*damp;
		body=mix(body,vec3(.137,.073,.028),age*(.183+.415*damp));
		metallic=.646-.247*age;
		rough=.324+.391*age+.161*damp;
		grain_dir=(patina.rb-vec2(.376))*.118;
	}else if(mode==2){
		vec3 wood=texture(walnut,UV*vec2(.916,1.326)+summer).rgb;
		float dark=1.-smoothstep(.061,.348,metric.y);
		body*=vec3(.41,.491,.447)+wood*2.167;
		body*=1.-dark*.253;
		rough=.634+.226*dark-.192*wood.g;
		grain_dir=(wood.rg-vec2(.251))*.179;
	}else if(mode==3 || mode==16){
		float chalk=.0;
		if(mode==3){
			chalk=texture(chalk_words,UV).r;
			// Preserve the old sign colour in the gutter at distance.
			float footprint=length(fwidth(UV)*vec2(512.,256.));
			chalk*=1.-smoothstep(7.,17.,footprint);
		}
		vec3 pigment=mix(vec3(.84,.797,.626),vec3(.983,.951,.772),texel);
		body=mix(body*(.853+.212*pore),pigment,chalk);
		rough=.871;
		glow=vec3(.119,.104,.077)*chalk;
	}else if(mode==4){
		// Offset rows of silver scales. The rim and the iridescent flank
		// change with view, but the pigment stays glued to the fish.
		vec2 cell=UV*vec2(119.,151.);
		cell.x+=.5*mod(floor(cell.y),2.);
		vec2 q=fract(cell)-.5;
		float ring=edge_band(length(q*vec2(.97,1.223)),.47,.063,aa*97.);
		float shimmer=.5+.5*sin(43.*UV.x+19.*UV.y+grazing*5.93);
		float fine=1.-smoothstep(.002,.013,aa);
		body*=.963+.079*texel+.236*ring*fine;
		body+=grazing*mix(vec3(.023,.087,.139),vec3(.134,.086,.033),shimmer);
		rough=.319-.149*ring*fine;
		metallic=.283;
		grain_dir=q*ring*.37*fine;
	}else if(mode==5 || mode==13 || mode==17){
		float fade=1.-smoothstep(.0007,.01,aa);
		vec2 strand=sin(UV*vec2(527.,419.));
		float weave=strand.x*strand.y*fade;
		body*=.961+.097*texel+.074*weave;
		if(mode==13){
			vec2 q=abs(fract(UV*vec2(7.,9.))-.5);
			vec2 region=1.-smoothstep(vec2(.173),vec2(.218),q);
			body=mix(body,vec3(.046,.154,.181),.381*(region.x+region.y));
		}
		rough=.838;
		grain_dir=vec2(.113,-.092)*weave;
	}else if(mode==6){
		body*=.979+.067*texel;
		rough=.19+.067*pore;
		metallic=.039;
		grain_dir=vec2(.039,-.051)*(texel-.5);
	}else if(mode==8 || mode==15 || mode==24){
		float glow_edge=grazing*grazing;
		// Wax and bloom keep the shaded side of the fruit readable.
		body*=.913+.117*pore+.086*texel;
		body=mix(body,body*1.462+vec3(.031,.035,.026),.619*glow_edge);
		rough=mode==15?.517:.33;
		if(mode==24){rough=.693;body*=.916+.126*texel;}
		grain_dir=vec2(.083,-.071)*(texel-.5);
	}else if(mode==9){
		vec2 reed=UV*vec2(74.,159.);
		vec2 q=fract(reed);
		float visible=1.-smoothstep(.002,.029,aa);
		vec2 arc=.5+.5*cos((q-.5)*6.283185);
		float alt=mod(floor(reed.x)+floor(reed.y),2.);
		float strand=mix(arc.x,arc.y,alt);
		body*=.913+visible*(.627*strand-.348);
		rough=.716;
		grain_dir=visible*vec2(.212,-.187)*(strand-.5);
	}else if(mode==10 || mode==11){
		body=biscuit(place,body,distance_fade);
		float wear=.0;
		if(mode==11){
			float cut=fract(UV.y*6.71+.432*cos(6.283*UV.x));
			wear=smoothstep(.719,.81,cut)*(1.-smoothstep(.839,.971,cut));
			body=mix(body,vec3(.837,.554,.272),wear*.413);
		}
		body*=.864+.224*pore+.083*texel;
		rough=.817;
		grain_dir=vec2(.173,-.139)*(texel-.5)+vec2(.0,.114)*wear;
	}else if(mode==12){
		vec2 q=UV-.5;
		float r=length(q);
		float ring=edge_band(r,.452,.006,aa);
		float small=edge_band(r,.091,.01,aa);
		float mark=edge_band(q.x,.0,.003,aa)*step(-.435,q.y)*step(q.y,-.324);
		body=mix(body,vec3(.027,.052,.066),max(ring,small));
		body=mix(body,vec3(.517,.07,.04),mark);
		rough=.281;
	}else if(mode==14 || mode==19){
		vec2 cell=UV*57.;
		float seed=grain(floor(cell));
		float size=.177+.238*seed;
		float air=1.-smoothstep(size-.047,size+.049,length(fract(cell)-.5));
		float hole=air*step(.57,seed)*(1.-smoothstep(.003,.021,aa));
		if(mode==14){
			body=mix(body,vec3(.42,.224,.061),hole*.796);
			grain_dir=hole*(fract(cell)-.5)*.44;
		}else{
			body*=.849+.129*pore+.076*texel;
		}
		rough=.57;
	}else if(mode==18){
		body*=.846+.127*texel+.219*grazing;
		body+=vec3(.009,.021,.029);
		rough=.16;
		metallic=.176;
	}else if(mode==21){
		float r=length(UV);
		float angle=atan(UV.y,UV.x+.0000001);
		float gold=edge_band(r,.486,.007,aa)+edge_band(r,.361,.006,aa);
		float belt=edge_band(r,.422,.052,aa);
		float blue=edge_band(r,.343,.005,aa)+edge_band(r,.469,.003,aa);
		float rhombus=abs(fract(angle*3.8197186)-.5)+abs(r-.421)*10.;
		float diamond=1.-smoothstep(.403,.427,rhombus);
		float joint=.0;
		if(r>.348){joint=edge_band(fract(angle*3.8197186),.5,.013,aa*3.);}
		vec3 clay=vec3(.731,.662,.481)*(.939+.117*texel);
		body=mix(clay,body,max(belt,blue));
		body=mix(body,vec3(.681,.414,.115),min(1.,gold+diamond));
		body=mix(body,vec3(.173,.135,.1),joint);
		rough=.247+.237*joint;
	}else if(mode==23){
		float r=length(metric.xz);
		float froth=smoothstep(.364,.396,r)+1.-smoothstep(.271,.294,r);
		body*=.717+.331*pore;
		body=mix(body,vec3(.517,.276,.113),froth*.653);
		rough=.159;
	}
	ALBEDO=max(body,vec3(.002));
	EMISSION=glow;
	ROUGHNESS=clamp(rough,.11,1.);
	METALLIC=metallic;
	NORMAL_MAP=vec3(.5+.5*grain_dir*distance_fade,1.);
}
