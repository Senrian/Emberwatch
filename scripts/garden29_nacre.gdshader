shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float opening=1.;
uniform bool alive=false;
uniform float glow=.0;
varying vec3 p;
varying float type;

void vertex(){
	p=VERTEX;
	type=COLOR.r;
	if(type>.55 && type<.76){
		vec2 hinge=vec2(.035,-.081);
		float angle=1.06*(1.-opening);
		mat2 rotate=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		VERTEX.yz=rotate*(VERTEX.yz-hinge)+hinge;
		NORMAL.yz=rotate*NORMAL.yz;
	}
}
void fragment(){
	vec3 up=normalize(NORMAL);
	if(dot(up,VIEW)<.0)up=-up;
	float edge=1.-max(.0,dot(up,VIEW));
	float grooves=COLOR.g;
	float thread=UV.y*96.+.38*sin(UV.x*24.);
	float fringe=.49+.22*cos(thread*2.13)+.28*sin(thread*.38);
	float ring= .57+.43*sin(grooves*1.31+edge*8.91+UV.y*6.18);
	vec3 ivory=vec3(.87,.83,.72);
	vec3 silver=vec3(.36,.69,.813);
	vec3 flush=vec3(.935,.547,.576);
	vec3 lilac=vec3(.233,.229,.448);
	vec3 tide=mix(flush,silver,ring);
	vec3 pearl=mix(ivory,tide,.27+edge*.53);
	float pulse=.71+.23*cos(TIME*2.137);
	if(type>.96){
		ALBEDO=pearl;
		ROUGHNESS=.167;
		METALLIC=.24;
		SPECULAR=.79;
		RIM=.76;
		RIM_TINT=.69;
		EMISSION=vec3(.557,.84,1.)*glow*(pulse+edge*.38);
	}else{
		vec3 outside=mix(vec3(.399,.183,.092),ivory,grooves);
		vec3 dye=type>.76?mix(lilac,vec3(.024,.039,.048),grooves):outside;
		float nacre=.088;
		if(type>.34 && type<.76){
			float theta=UV.x*6.2831853;
			float radius=UV.y+.018*sin(theta*11.+2.6*UV.y)+.023*sin(4.*theta);
			float growth=.47+.28*sin(56.*radius)+.16*sin(117.*radius)+.09*grooves;
			float band=smoothstep(.53,.86,growth);
			float salts=.53+.2*sin(5.*theta+18.*radius)+.23*sin(7.*theta-7.*radius);
			vec3 crust=mix(vec3(.19,.079,.047),vec3(.136,.138,.119),salts);
			dye=mix(crust,vec3(.61,.426,.28),.28*grooves+.34*band);
			dye=mix(dye,ivory,.54*smoothstep(.69,.92,salts)*band+.18*fringe);
			nacre=COLOR.b*(1.-smoothstep(.82,.98,UV.y));
		}
		vec3 inner=mix(pearl,silver,.19)*(.79+.27*COLOR.b);
		vec3 body=mix(dye,inner,nacre);
		ALBEDO=body*(.74+.19*fringe+.19*grooves);
		ROUGHNESS=mix(.53,.19,nacre);
		METALLIC=.14+.16*nacre;
		SPECULAR=.55;
		RIM=.18*edge;
		if(alive){
			float seam=smoothstep(.84,1.,UV.y)*.059;
			EMISSION=vec3(.103,.171,.211)*pulse*(nacre+seam);
		}
	}
	NORMAL=up;
}
