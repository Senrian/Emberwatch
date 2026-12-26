shader_type spatial;
render_mode cull_disabled, depth_draw_always, diffuse_burley, specular_schlick_ggx;
uniform sampler2D eddies : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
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
	float deep=max(0.,VERTEX.z-co.z/co.w);
	float along=UV.y;
	float across=UV.x;
	vec4 a=texture(eddies,vec2(across*.079,along*.090-TIME*.101));
	vec4 b=texture(eddies,vec2(across*.232,along*.197-TIME*.241)+a.rg*.094);
	vec4 c=texture(eddies,vec2(across*.366,along*.089-TIME*.363)+a.gb*.063);
	vec4 cascade=texture(eddies,vec2(across*.145,(along-surface.y)*.062-TIME*.84)+.061*b.rb);
	float shear=a.b*.6+b.b*.24+c.a*.16;
	float line=abs(across)+.35*sin(along*1.34)+.42*(b.g-.5);
	float notches=sin(1.26*across+2.56)*.46+.38*sin(.67*across+.85)+.28*cos(across*5.41);
	float gap=smoothstep(.54,1.07,notches+.68*(cascade.g-.5));
	float spill=smoothstep(-.64,.54,UV2.x-.27-line+1.69*(cascade.r-.5)+notches);
	spill*=1.-gap*.91;
	float fade=mix(smoothstep(-2.54,-.21,bank),spill,waterfall);
	fade*=smoothstep(5.,17.,along)*(1.-smoothstep(1079.,1108.,along));
	if(fade<.017)discard;
	float bubbles=smoothstep(.46,.78,shear+.21*rapid);
	float contact=(1.-smoothstep(.04,.73,deep))*(.46+.54*c.b);
	float white=max(contact,bubbles)*(.24+.85*rapid);
	float streaks=smoothstep(.08,.68,mix(c.b,cascade.a,.45)+cascade.b*.26);
	float gust=1.-smoothstep(44.,260.,range_m);
	vec2 displacement=((a.rg-.5)*.17+(b.rg-.5)*.14+(c.rg-.5)*.08*rapid)*(.6+gust*.51)*(1.+weather*.41+rapid*.7);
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
	white=clamp(mix(white,.41+.59*streaks-.15*gap,waterfall),0.,1.);
	vec3 n=normalize(local_up);
	vec3 side=normalize(cross_stream);
	vec3 tangent=normalize(cross(n,side));
	vec3 direction=normalize(n+side*displacement.x+tangent*displacement.y);
	vec3 towards=normalize(CAMERA_POSITION_WORLD-surface);
	float fresnel=pow(1.-clamp(dot(direction,towards),0.,1.),3.4);
	float absorb=1.-exp(-.71*deep);
	vec3 jade=mix(vec3(.047,.191,.127),vec3(.006,.072,.084),absorb);
	jade+=vec3(.033,.05,.032)*smoothstep(.31,.81,a.a+b.a*.36)*(1.-absorb);
	jade+=fresnel*vec3(.082,.139,.18);
	vec3 spray=mix(vec3(.29,.48,.49),vec3(.88,.95,.92),.45*cascade.a+.55*streaks);
	ALBEDO=mix(jade,spray,white);
	NORMAL=normalize((VIEW_MATRIX*vec4(direction,0.)).xyz);
	ROUGHNESS=mix(.147+.099*rapid,.63,white);
	SPECULAR=.83-.62*white;
	METALLIC=.075*(1.-white);
	ALPHA=fade*mix(clamp(.18+.59*absorb+.37*fresnel,.12,.97),.983,white);
}
