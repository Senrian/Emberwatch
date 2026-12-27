shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_burley, specular_schlick_ggx;
uniform sampler2D granite: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D calcite: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cleft: hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lichen: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 climate=vec3(.0);
uniform float tree_range=93.;
uniform vec3 strata: source_color;
uniform bool volcanic=false;
uniform bool northern=false;
uniform bool ivory=false;
uniform bool slate=false;
varying vec3 p;
varying vec3 face;

void vertex(){
	p=VERTEX;
	face=NORMAL;
}
void fragment(){
	vec3 n=normalize(face);
	vec3 axis=pow(abs(n),vec3(3.27));
	axis/=max(.001,axis.x+axis.y+axis.z);
	vec2 drift=vec2(p.x-.435*p.z,p.z+p.y*.78);
	vec3 flecks=texture(granite,drift*.197).rgb;
	float folded=p.y+.183*p.x-.087*p.z+.51*flecks.r+.29*sin(p.z*.4+p.x*.23);
	vec2 a=vec2(p.z,-folded)*vec2(.086,.121);
	vec2 b=vec2(p.x,-folded)*vec2(.073,.127);
	vec2 roof=p.xz*.142;
	vec3 dry=texture(calcite,a).rgb*axis.x+texture(granite,roof).rgb*axis.y+texture(calcite,b).rgb*axis.z;
	float stain=texture(lichen,drift*.065).g;
	float depth=clamp(.72+1.51*dry.g,.51,1.32);
	vec3 body=dry*strata*(.47+1.86*flecks);
	float bleaching=smoothstep(.33,.72,n.y+.76*flecks.g)*(.28+.36*COLOR.b);
	float chalk=pow(abs(sin(folded*2.42+1.93*dry.g)*cos(folded*.847)),5.);
	body*=.88+.22*chalk+.023*sin(folded*9.12);
	float moss=smoothstep(.48,.92,n.y+1.38*stain+.43*flecks.g);
	float shore=1.-smoothstep(-8.3,-4.7,p.y+flecks.g*1.83);
	float spray=clamp(shore+.29*climate.y,.0,1.);
	if(volcanic) {
		float oxide=smoothstep(.43,.85,dry.r+stain+.38*chalk);
		body=mix(body,vec3(.171,.06,.022)*depth,.68*oxide);
		moss*=.29;
	}else if(slate) {
		float lamina=sin(16.*folded+4.71*dry.r+2.13*flecks.g);
		float cleave=smoothstep(.44,.96,lamina);
		body=mix(body,vec3(.093,.103,.114)*depth,.46+.16*cleave);
		body*=.79+.47*chalk+.092*lamina;
	}else if(ivory) {
		float blue=.61*flecks.g+.27*COLOR.g;
		vec3 nacre=mix(vec3(.726,.684,.523),vec3(.329,.58,.591),blue);
		body=mix(nacre*depth,vec3(dot(body,vec3(.32,.51,.17))),.37);
		moss*=.51;
	}else if(northern) {
		float driftline=smoothstep(.16,.653,n.y+.47*stain+.42*flecks.g+.18*climate.z);
		body=mix(body,vec3(.58,.707,.784)*depth,driftline);
		moss=.0;
	}else{
		body=mix(body,vec3(.521,.487,.389)*depth,.16+bleaching*.51);
	}
	body=mix(body,vec3(.072,.129,.041)*depth,moss*.61);
	ALBEDO=body*(1.-.417*spray)*(.63+.58*COLOR.b);
	ROUGHNESS=.868-.427*spray;
	SPECULAR=.22+.31*spray;
	if(distance(CAMERA_POSITION_WORLD,p)<tree_range*2.1){
		vec2 k=texture(cleft,a).xy-.5;
		vec2 l=texture(cleft,b).xy-.5;
		vec2 m=texture(cleft,roof).xy-.5;
		vec3 rock=vec3(.0,-k.y,k.x)*axis.x+vec3(m.x,.0,m.y)*axis.y+vec3(l.x,-l.y,.0)*axis.z;
		n=normalize(n+rock*1.42);
	}
	NORMAL=mat3(VIEW_MATRIX)*n;
}
