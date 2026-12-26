shader_type sky;
uniform sampler2D noon : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stars : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 blend;
uniform float boreal;
uniform float season_time;
uniform vec3 solar;
uniform float overcast=0.;

float hash(float x){return fract(sin(x*783.22+46.71)*8574.139);}
float wave(float a){
	float x=fract(a);
	return mix(hash(floor(a)),hash(floor(a)+1.),x*x*(3.-2.*x));
}
void sky(){
	vec3 ray=normalize(EYEDIR);
	vec3 c=vec3(0.);
	if(blend.x>.0002) c+=blend.x*texture(noon,SKY_COORDS).rgb;
	if(blend.y>.0002) c+=blend.y*texture(dusk,SKY_COORDS).rgb*vec3(1.13,.931,.83);
	if(blend.z>.0002) c+=blend.z*texture(stars,SKY_COORDS).rgb*vec3(.73,.91,1.28);
	float ang=max(0.,dot(ray,solar));
	c+=vec3(1.,.64,.37)*pow(ang,170.)*(blend.x*.64+blend.y*2.3);
	c+=vec3(2.,1.48,.86)*smoothstep(.99976,.99993,ang)*(1.-blend.z);
	if(boreal>.01 && ray.y>0.0){
		float a=atan(ray.x,-ray.z);
		float fade=smoothstep(.02,.24,ray.y)*(1.-smoothstep(1.5,2.9,abs(a)))*boreal;
		float t=season_time*.064;
		float theta=asin(clamp(ray.y,0.,1.));
		float sway=.24+wave(1.8*a-t*.3)*.21+.085*sin(t+a*6.)+.021*wave(a*16.+t);
		float beams=wave(43.*a+t*2.)*.47+wave(123.*a+t)*.19+wave(6.*a-t)*.34;
		float z=theta-sway-.004*wave(a*140.+t);
		float layer=smoothstep(-.019,.025,z)*exp(-max(0.,z)*7.7);
		float veil=smoothstep(-.035,.027,z+.102)*exp(-max(.0,z+.102)*15.);
		vec3 ribbon=mix(vec3(.044,1.18,.69),vec3(.35,.27,1.04),smoothstep(.012,.34,z));
		c+=fade*(layer*ribbon*(.4+1.46*beams)+veil*vec3(.09,.66,.65)*beams);
	}
	if(overcast>.001){
		vec3 grey=vec3(.56,.66,.76)*(blend.x+.57*blend.y+.13*blend.z);
		float light=dot(c,vec3(.21,.72,.07));
		grey*=.56+.22*min(1.,light)+.38*(1.-max(.0,ray.y));
		c=mix(c,grey,overcast*.88);
	}
	COLOR=c;
}
