shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/atmosphere_clouds.gdshaderinc"

uniform sampler2D asphalt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D exposed:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D oxide:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap,repeat_enable;
uniform float dark=0.;
uniform float wet=0.;
varying vec3 point;
varying vec3 weights;
varying vec3 local;

float band(float x,float center,float half_width,float aa) {
	return 1.-smoothstep(half_width-aa,half_width+aa,abs(x-center));
}

void vertex() {
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local=VERTEX;
	vec3 w=abs((MODEL_NORMAL_MATRIX*NORMAL).xyz);
	w=w*w*w*w;
	weights=w/max(.001,w.x+w.y+w.z);
}
void fragment() {
	if(!FRONT_FACING) NORMAL=-NORMAL;
	int type=int(UV.x+.5);
	vec3 col=pow(max(vec3(.001),COLOR.rgb),vec3(2.2));
	vec2 plane=point.xy*weights.z+point.xz*weights.y+point.zy*weights.x;
	float distance_m=length(VERTEX);
	float detail=1.-smoothstep(9.,41.,distance_m);
	float speck=(atmosphere_hash(floor(plane*217.))-.5)*detail;
	float metal=0.;
	float shine=.75;
	float varnish=0.;
	float light=atmosphere_shade(point);
	if(type==100) {
		// UV2 carries metric lateral offset and chainage, so the wheel
		// tracks and markings follow the horizontal and vertical curves.
		vec2 p=UV2;
		float x=abs(p.x);
		float s=p.y;
		vec2 uv=p*vec2(.202,.189);
		vec3 t=texture(asphalt,uv).rgb;
		float chipped=texture(exposed,uv*1.17).r;
		float gran=texture(oxide,uv*.166).r;
		float streak=band(x,1.38,.12,.216)+band(x,3.124,.101,.237);
		float shoulder=smoothstep(4.17,4.59,x);
		col=(.038+t*.958)*(.769+.216*streak+.093*gran+speck*.142);
		col*=1.-.171*shoulder;
		float aa=clamp(fwidth(x)*.71,.006,.138);
		float y=band(x,.123,.057,aa);
		float ap=band(x,4.234,.084,aa);
		float inside=smoothstep(9.,16.,s);
		float edge=ap*smoothstep(22.,39.,s);
		float grit=clamp(.697+1.67*chipped+.39*speck,.15,.997);
		float crossing=band(s,12.,1.374,.047)*band(mod(p.x+.413,.81),.41,.214,aa)*(1.-smoothstep(4.14,4.209,x));
		float stopline=band(s,14.911,.161,aa)*step(p.x,-.184)*(1.-smoothstep(4.121,4.211,x));
		float white=max(max(edge,crossing),stopline);
		if(s>50. && s<80. && p.x<-.247) {
			float pos=mod(s-50.,5.28);
			white=max(white,band(pos,2.61,.126,aa)*(1.-smoothstep(4.09,4.2,x)));
		}
		col=mix(col,vec3(.82,.805,.656),white*grit);
		col=mix(col,vec3(.853,.546,.069),y*inside*grit);
		float rut=clamp(.291+.559*streak+.171*gran-.148*grit,.0,1.);
		float film=wet*(.62+.417*rut);
		col*=1.-.22*film;
		shine=.829-.143*streak-.437*film-.081*white;
		varnish=.041+.756*film;
		vec2 n=texture(relief,uv).xy*2.-1.;
		NORMAL=normalize(NORMAL+vec3(n*(.027+.083*detail),.0));
	} else if(type==101 || type==102 || type==103) {
		vec2 p=type==101 ? UV2*.296 : plane*.178;
		vec3 tex=texture(stone,p).rgb;
		tex=mix(tex,texture(exposed,p*.742).rgb,type==103?.63:.266);
		col*=mix(vec3(.503),tex*1.791,.72);
		if(type==103){
			float scratch=texture(oxide,vec2(dot(point.xz,vec2(.673,.851))*.106,point.y*.029)).r;
			col*=.861+.563*scratch;
		}
		if(type==101){
			float lip=band(mod(UV2.y,2.996),.059,.009,.017);
			col*=1.-.497*lip;
		}
		col*=1.+speck*.207-wet*.221;
		shine=.816-.267*wet+.074*speck;
	} else if(type==108 || type==115 || type==111){
		float energy=(type==115?2.84:(type==111?.341:4.081));
		if(type==108)energy*=.131+.869*step(.1,sin(TIME*3.032));
		EMISSION=col*(.071+energy*dark);
		varnish=.481;
		shine=.217;
	} else if(type==110 || type==114) {
		col*=.897+.161*speck;
		shine=.874-wet*.413;
		metal=type==114?.381:.02;
	} else {
		vec3 rust=texture(oxide,plane*.249).rgb;
		float aged=type==113?.698:(type==106?.186:.077);
		float mask=clamp((.42+.155*speck+2.78*(rust.r-rust.g))*aged,.0,1.);
		col=mix(col,rust*.917,mask);
		col*=.971+.147*speck-.104*wet;
		metal=type==104 || type==112 || type==117?.627:.122;
		if(type==109)metal=.434;
		shine=.327+.276*mask+.119*speck-.089*wet;
		varnish=.227+wet*.363;
	}
	ALBEDO=clamp(col*light,vec3(.001),vec3(1.));
	ROUGHNESS=clamp(shine,.094,.946);
	METALLIC=metal;
	CLEARCOAT=varnish;
	CLEARCOAT_ROUGHNESS=.341;
}
