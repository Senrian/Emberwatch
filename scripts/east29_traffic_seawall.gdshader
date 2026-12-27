shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Tide stain follows world height. Face projections keep grain direction on
// old tread boards, broad concrete panels and the sides of the sheet piles.
uniform sampler2D boards : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D street : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D oxide : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet=0.;
uniform float dark=0.;
instance uniform float phase=0.;
instance uniform float power=0.;
varying vec3 local;
varying vec3 shore;
varying vec3 face;

float salt(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.11369,.13787,.1031));
	q+=dot(q,q.zyx+33.33);
	return fract((q.x+q.y)*q.z);
}
void vertex(){
	local=VERTEX;
	shore=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=abs(NORMAL);
	face=face*face*face*face;
	face/=max(.001,dot(face,vec3(1.)));
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	int kind=int(UV.x+.5);
	vec3 base=pow(max(vec3(.0001),COLOR.rgb),vec3(2.2));
	vec2 p=local.xy*face.z+local.xz*face.y+local.zy*face.x;
	vec2 world=shore.xy*face.z+shore.xz*face.y+shore.zy*face.x;
	float detail=1.-smoothstep(6.,27.,length(VERTEX));
	float speck=(salt(floor(p*411.))-.5)*detail;
	float height=shore.y+.113*sin(shore.x*2.53+shore.z*.52)+speck*.165;
	float saltband=1.-smoothstep(-7.45,-6.44,height);
	float water=clamp(wet*.81+saltband,.0,1.);
	float rough=.657;
	float metal=.0;
	float glaze=.0;
	if(kind==1){
		vec2 xy=vec2(p.x*.327,p.y*1.41+phase);
		vec3 tex=texture(boards,xy).rgb;
		float strand=.947+.078*sin(p.y*491.+1.93*sin(12.7*p.x)+.833*sin(23.3*p.y))*detail;
		base*=mix(vec3(.427),tex*2.29,.794)*strand;
		base*=1.+.16*speck-.22*water;
		rough=.786-water*.286+speck*.17;
	}else if(kind==6 || kind==90){
		vec2 xy=world*.257;
		if(kind==6){
			vec3 tex=texture(wall,xy).rgb;
			base*=mix(vec3(.635),tex*2.349,.687);
		}else{
			vec3 tex=texture(street,xy).rgb;
			vec2 grain=texture(stone_normal,xy).xy*2.-1.;
			NORMAL=normalize(NORMAL+vec3(grain.x,grain.y,.0)*(.061+.171*detail));
			base*=mix(vec3(.639),tex*2.179,.691);
		}
		base*=.982+.176*speck-.29*water;
		rough=.81-.314*water+.07*speck;
	}else if(kind==2 || kind==73 || kind==91 || kind==92){
		float aged=kind==91?.754:(kind==92?.27:.043);
		vec3 rust=texture(oxide,p*.324+phase).rgb;
		float mask=clamp(aged*(.601+1.96*(rust.r-rust.g)+speck*.146)+saltband*.2,.0,1.);
		base=mix(base,rust*.972,mask);
		base*=1.+speck*.097;
		metal=(kind==2?.818:.312)*(1.-mask*.72);
		rough=.227+mask*.49+.062*speck+water*.072;
		glaze=(kind==73?.374:.05)+water*.193;
	}else if(kind==4 || kind==5 || kind==10 || kind==22){
		base*=.96+.129*speck+.162*detail*sin(p.x*341.)*sin(p.y*329.);
		rough=.77-.222*water;
	}else if(kind==8 || kind==93 || kind==94 || kind==95){
		float flash=1.;
		if(kind==94){
			float s=mod(TIME+phase,4.67);
			flash=.058+smoothstep(.0,.11,s)*(1.-smoothstep(.27,.404,s))+.82*smoothstep(.61,.684,s)*(1.-smoothstep(.922,.991,s));
		}
		if(kind==95)flash=.12+.88*step(.34,sin(TIME*2.41+phase));
		EMISSION=base*(.13+dark*(kind==93?.834:4.171))*flash;
		rough=.183;
		metal=.291;
		glaze=.7;
	}else if(kind==96){
		float second=mod(TIME+phase,3.73);
		float dark_flash=1.-smoothstep(.16,.211,second);
		float relay=.64+.36*step(.27,sin(TIME*4.96));
		base=mix(base,vec3(.14,.93,.69),power*.673);
		float intensity=mix(.048+.661*dark_flash,relay,power);
		EMISSION=base*intensity*(2.14+dark*5.68);
		rough=.112;
		metal=.218;
		glaze=.84;
	}else if(kind==9){
		float glint=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
		base=mix(base,vec3(.471,.588,.614),.134+.563*glint);
		rough=.106;
		metal=.436;
		glaze=.78;
	}else if(kind==72){
		base*=.916+speck*.271;
		rough=.873-water*.417;
	}else if(kind==80){
		float hole=1.-smoothstep(.24,.37,length(fract(p*57.)-.5));
		base*=1.-hole*(.37+.434*detail);
		rough=.381+.081*speck;
		metal=.582;
	}else{
		base*=1.+.132*speck;
		rough=.671-.216*water;
	}
	base=mix(base,vec3(.048,.083,.038),saltband*(.284+speck*.089));
	ALBEDO=max(base,vec3(.00021));
	ROUGHNESS=clamp(rough,.08,.986);
	METALLIC=metal;
	CLEARCOAT=glaze;
	CLEARCOAT_ROUGHNESS=.267;
}
