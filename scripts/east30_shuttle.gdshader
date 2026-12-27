shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// All opaque finishes are in one batch. A rubbed salt line and dirt at
// fittings are baked in object space so they follow the launch in a swell.
uniform sampler2D oxide:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D timber:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float night=0.;
uniform float damp=0.;
varying flat int finish;
varying vec3 p;
varying vec3 axes;
float speck(vec2 q){
	vec3 a=fract(q.xyx*vec3(.1073,.1081,.0973));
	a+=dot(a,a.yzx+31.32);
	return fract((a.x+a.y)*a.z);
}

void vertex(){
	finish=int(UV.x+.5);
	p=VERTEX;
	axes=abs(NORMAL);
	axes*=axes;
	axes*=axes;
	axes/=max(.001,dot(axes,vec3(1.)));
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 c=pow(max(COLOR.rgb,vec3(.002)),vec3(2.2));
	float dist=length(VERTEX);
	float near=1.-smoothstep(12.,47.,dist);
	vec2 st=p.zy*axes.x+p.xz*axes.y+p.xy*axes.z;
	vec3 grit=texture(oxide,st*.312).rgb;
	float grain=(speck(floor(st*472.))-.5)*near;
	float rough=.554;
	float metal=0.;
	float glazing=.0;
	float rain=clamp(damp*axes.y,0.,1.);
	if(finish==73 || finish==102){
		float line=p.y+.103*grit.r+.027*sin(31.*p.z+.26*sin(p.x*19.));
		float brine=1.-smoothstep(.015,.561,line);
		float patina=smoothstep(.01,.154,grit.r)*brine;
		float tide=1.-smoothstep(.0,.073,abs(line-.179));
		c*=.897+.268*grit.r+grain*.041;
		c=mix(c,vec3(.085,.13,.082),patina*.48);
		c+=tide*vec3(.10,.094,.067);
		rough=.294+.086*grit.r+.055*grain-.121*rain;
		glazing=.442+brine*.351+rain*.154;
		metal=.142;
	}else if(finish==2){
		c*=.906+grit.r*.24+grain*.078;
		metal=.821;
		rough=.229+grit.g*.154+grain*.088-rain*.058;
	}else if(finish==103 || finish==93){
		float caulk=smoothstep(.443,.491,abs(fract(st.x*6.12)-.5))*near;
		float joint=smoothstep(.482,.496,abs(fract(st.y*.693+floor(st.x*6.12)*.343)-.5))*near;
		if(p.y>3.41 || finish==93){
			vec3 board=texture(timber,st*vec2(1.526,.47)).rgb;
			c*=clamp(.613+board*2.743,vec3(.41),vec3(1.65));
			c*=1.-.367*max(caulk,joint);
		}else{
			float pattern=sin((st.x+st.y)*186.)*sin((st.x-st.y)*186.);
			c*=.92+grit.r*.146+near*.072*pattern;
			c*=1.-.326*smoothstep(.493,.5,abs(fract(p.z*.433)-.5))*near;
		}
		rough=.713+grain*.185-rain*.29;
	}else if(finish==8 || finish==105){
		EMISSION=c*(finish==105?(1.676+night*4.12):(.346+night*1.223));
		rough=.182;
	}else if(finish==72){
		c*=.909+.251*grit.g+grain*.171;
		rough=.723-rain*.146;
	}else if(finish==10 || finish==4 || finish==5){
		float thread=sin(st.x*468.)*sin(st.y*531.);
		c*=1.+grain*.147+thread*near*.114;
		rough=.739+grain*.143;
	}else if(finish==95){
		EMISSION=c*(.172+night*.498);
	}
	ALBEDO=c;
	ROUGHNESS=rough;
	METALLIC=metal;
	CLEARCOAT=glazing;
	CLEARCOAT_ROUGHNESS=.206;
}
