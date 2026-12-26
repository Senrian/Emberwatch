shader_type spatial;
render_mode cull_disabled, depth_draw_always, diffuse_burley, specular_schlick_ggx;
uniform sampler2D eddies : filter_linear_mipmap_anisotropic, repeat_enable;
#include "res://scripts/riverbend_glass.gdshaderinc"
uniform bool economy=false;
uniform float weather = 0.;
uniform vec4 wakes[6];
varying vec3 surface;
varying vec3 local_up;
varying vec3 cross_stream;
varying vec2 current;
varying float curtain;

// UV in metres, across the channel and along the course respectively.
// UV2 carries the distance of the cut bank from the centre, and turbulence.
void vertex() {
	current=COLOR.rg*2.-1.;
	curtain=COLOR.b;
	float phase=UV.y*1.62-TIME*2.83;
	float flex=.022*sin(phase+UV.x*.63)+.031*sin(phase*.48-UV.x*1.67)+.012*cos(phase*2.3+UV.x*2.56);
	VERTEX+=NORMAL*flex*(.61+UV2.y*1.68);
	if(curtain>.01){
		float lane=sin(UV.x*2.18+.31)+sin(UV.x*4.37-1.49)*.33;
		VERTEX.xz+=current*(.79*lane+.26*sin(UV.y*1.88-TIME*14.3+lane*4.18))*curtain;
		VERTEX.xz+=vec2(-current.y,current.x)*.29*sin(UV.y*2.16-UV.x*1.13)*curtain;
	}
	surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local_up=NORMAL;
	cross_stream=vec3(-current.y,0.,current.x);
}
void fragment() {
	float bank=UV2.x-abs(UV.x);
	float rapid=UV2.y;
	float range_m=distance(CAMERA_POSITION_WORLD,surface);
	float waterfall=smoothstep(.12,.7,curtain);
	float p=texture(scene_depth,SCREEN_UV).r;
	vec4 co=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,p,1.);
	vec3 away=VERTEX-co.xyz/max(.000001,co.w);
	float segment=max(0.,away.z);
	// Measure depth normal to the sheet. At a grazing angle, a few
	// centimetres of water should still expose the sand and wet gravel.
	float bed=max(0.,dot(mat3(INV_VIEW_MATRIX)*away,normalize(local_up)));
	float deep=mix(min(segment,bed+min(.148,.123*segment)),segment,waterfall);
	float skim=smoothstep(.003,.113,deep);
	float along=UV.y;
	float across=UV.x;
	vec4 a=texture(eddies,vec2(across*.079,along*.090-TIME*.101));
	vec4 b=texture(eddies,vec2(across*.232,along*.197-TIME*.241)+a.rg*.094);
	vec4 c=texture(eddies,vec2(across*.366,along*.089-TIME*.363)+a.gb*.063);
	vec4 cascade=vec4(.5);
	if(waterfall>.0){
		vec2 lane=vec2(across*.568,(along-surface.y)*.023-TIME*.452);
		vec4 wide=texture(eddies,lane*.51+.044*b.rb);
		cascade=mix(wide,texture(eddies,lane+.139*wide.bg),.58);
	}
	float shear=a.b*.6+b.b*.24+c.a*.16;
	float line=abs(across)+.35*sin(along*1.34)+.42*(b.g-.5);
	float notches=sin(1.26*across+2.56)*.46+.38*sin(.67*across+.85)+.28*cos(across*5.41);
	float gap=smoothstep(.54,1.07,notches+.68*(cascade.g-.5));
	float spill=smoothstep(-.64,.54,UV2.x-.27-line+1.69*(cascade.r-.5)+notches);
	spill*=1.-gap*.91;
	float fade=mix(smoothstep(-2.54,-.21,bank),spill,waterfall);
	fade*=smoothstep(5.,17.,along)*(1.-smoothstep(1079.,1108.,along));
	if(fade<.017)discard;
	float torrent=smoothstep(.17,.76,rapid);
	float tumble=smoothstep(.1,.42,rapid);
	float bubbles=smoothstep(.49,.79,shear+.13*rapid);
	float contact=(1.-smoothstep(.017,.291,deep))*(.29+.71*c.b);
	float lace=(1.-smoothstep(.009,.049+fwidth(deep),abs(deep-.019-.042*b.r)))*smoothstep(.32,.72,c.a+.18*a.b);
	float white=max(contact*.29,bubbles)*(.018+.122*tumble+.72*torrent)+lace*(.094+.16*tumble);
	float streaks=smoothstep(.21,.71,mix(c.b,cascade.a,.78)+cascade.b*.17);
	float gust=1.-smoothstep(44.,260.,range_m);
	vec2 displacement=((a.rg-.5)*.077+(b.rg-.5)*.074+(c.rg-.5)*.083*rapid)*(.61+gust*.49)*(1.+weather*.51+rapid*.96);
	// Small wind ripples run obliquely across the larger current.
	if(range_m<49. && waterfall<.38){
		vec2 wind=surface.xz*mat2(vec2(.67,.33),vec2(-.52,1.42));
		vec2 rip=texture(eddies,wind+TIME*vec2(.17,-.19)+b.rg*.083).rg;
		displacement+=(rip-.5)*(.028+.042*weather)*(1.-smoothstep(14.,49.,range_m));
	}
	if(range_m<27. && waterfall<.2) {
		for(int j=0;j<6;j++){
			vec4 drop=wakes[j];
			if(drop.z<0. || drop.z>1.5)continue;
			vec2 offset=surface.xz-drop.xy;
			float r=length(offset);
			float x=(r-.18-drop.z*1.19);
			float force=exp(-61.*x*x)*drop.w*(1.-smoothstep(.16,1.48,drop.z));
			vec2 impulse=offset/(r+.01)*force*cos(35.*x);
			displacement+=vec2(dot(impulse,cross_stream.xz),dot(impulse,current))*.18;
			white+=force*b.b*.72;
		}
	}
	float vein=smoothstep(.094,.637,cascade.r*.44+cascade.g*.31+streaks*.25-.13*gap);
	float fingers=smoothstep(-.93,1.08,notches*1.31+.38*sin(across*10.53+.86*cascade.g)+.31);
	white=clamp(mix(white,.121+.29*vein+.19*streaks+.38*fingers-.27*gap,waterfall),0.,1.);
	vec3 n=normalize(local_up);
	vec3 side=normalize(cross_stream);
	vec3 tangent=normalize(cross(n,side));
	vec3 direction=normalize(n+side*displacement.x+tangent*displacement.y);
	vec3 towards=normalize(CAMERA_POSITION_WORLD-surface);
	float facing=clamp(dot(direction,towards),0.,1.);
	float fresnel=.034+.94*pow(1.-facing,3.94);
	float absorb=1.-exp(-.716*deep);
	vec3 jade=mix(vec3(.041,.121,.086),vec3(.007,.048,.051),absorb);
	jade+=vec3(.027,.035,.014)*smoothstep(.28,.76,a.a+b.a*.34)*(1.-absorb);
	jade+=fresnel*vec3(.041,.068,.093);
	vec3 spray=mix(vec3(.109,.182,.19),vec3(.716,.81,.784),.42*cascade.a+.58*streaks);
	float glass=0.;
	vec3 bank_light=vec3(0.);
	if(!economy && range_m<84. && waterfall<.11 && facing<.79 && towards.y>.005){
		vec3 ripple=normalize(mix(vec3(.0,1.,.0),direction,.43+.29*tumble));
		vec3 ray=reflect(-towards,ripple);
		ray.y=max(ray.y,.008);
		vec4 echo=bank_reflection(mat3(VIEW_MATRIX)*ray,PROJECTION_MATRIX,SCREEN_UV,FRAGCOORD.z);
		glass=(.139+.683*fresnel)*echo.a*smoothstep(.002,.091,towards.y)*(1.-smoothstep(.49,.79,facing))*(1.-smoothstep(39.,84.,range_m))*(1.-.87*torrent)*(1.-white);
		bank_light=echo.rgb;
	}
	ALBEDO=mix(jade,spray,white)*(1.-glass);
	EMISSION=bank_light*glass;
	NORMAL=normalize((VIEW_MATRIX*vec4(direction,0.)).xyz);
	ROUGHNESS=mix(.159+.137*rapid+.037*weather,.63,white);
	SPECULAR=(.574-.452*white)*(1.-glass*.92);
	METALLIC=.016*(1.-white);
	float body=clamp(.115+.74*absorb+.63*fresnel+.18*glass,.09,.971);
	ALPHA=fade*mix(body,.979,white)*mix(.032+.968*skim,1.,waterfall);
}
