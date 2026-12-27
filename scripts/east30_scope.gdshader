shader_type canvas_item;
render_mode unshaded;
// Small-field simulation at the observatory. Coordinates are expressed in
// angular field units. Magnification changes pixel pitch, not sky position.
uniform vec2 sight;
uniform vec2 drift;
uniform float magnification;
uniform float exposure;
uniform vec2 binary;
uniform vec2 planet;
uniform vec2 cloud;
uniform int tracking;
uniform float clarity;
uniform int focused;
const mat2 tilt=mat2(vec2(.928,-.372),vec2(.372,.928));

float saturate(float x){return clamp(x,0.,1.);}
vec2 hashv(vec2 p){
	vec3 f=fract(vec3(p.xyx)*vec3(.1031,.1191,.1379));
	f+=dot(f,f.yzx+33.23);
	return fract((f.xx+f.yz)*f.zy);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hashv(i).x,hashv(i+vec2(1,0)).x,f.x),
		mix(hashv(i+vec2(0,1)).x,hashv(i+vec2(1,1)).x,f.x),f.y);
}
float gas(vec2 p){
	float f=.0;
	float t=.475;
	for(int i=0;i<6;i++){
		f+=t*noise(p);
		t*=.534;
		p=(tilt*p)*2.091+vec2(7.,3.1);
	}
	return f;
}
vec3 stars(vec2 p,float pix){
	vec2 grid=floor(p);
	vec2 h=hashv(grid);
	vec2 offset=.2+.6*hashv(grid+7.23);
	float d=length(fract(p)-offset)/pix;
	float lum=.11+pow(h.x,8.)*2.4;
	vec3 hue=mix(vec3(.48,.73,1.),vec3(1.,.85,.63),h.y);
	return hue*lum*(exp(-1.23*d*d)+.126*exp(-.72*d));
}

vec3 giant(vec3 src,vec2 p){
	vec2 t=tilt*p;
	float d=length(t);
	if(d>2.84)return src;
	float z=sqrt(max(.0,1.-dot(t,t)));
	float r=length(t*vec2(1.,3.51));
	vec3 light=normalize(vec3(-.77,-.48,.129));
	vec3 axis=vec3(.0,-.959,.284);
	float inv=dot(vec3(t,z),axis);
	float seams=sin(inv*93.+noise(t*13.)*.96)*.026+sin(inv*38.)*.062+sin(inv*21.)*.075;
	float diffuse=saturate(dot(vec3(t,z),light));
	vec3 sphere=mix(vec3(.76,.549,.341),vec3(1.,.887,.644),saturate(.54+.27*cos(inv*16.)+seams*3.2));
	sphere*=.067+.97*pow(diffuse,.71);
	sphere+=vec3(.09,.147,.241)*pow(1.-z,2.)*diffuse;
	float shadow=smoothstep(.716,.757,t.y+.21*z)*(1.-smoothstep(.787,.812,t.y+.21*z));
	sphere*=1.-.42*shadow;
	float mask=1.-smoothstep(.981,1.017,d);
	src=mix(src,sphere,mask);
	float rings=smoothstep(1.23,1.44,r)*(1.-smoothstep(2.36,2.395,r));
	rings*=.84+.15*sin(r*114.)+.11*sin(r*54.)+.066*cos(9.*r);
	rings*=1.-.88*(smoothstep(1.865,1.912,r)-smoothstep(1.944,1.99,r));
	rings*=1.-.48*(smoothstep(2.146,2.171,r)-smoothstep(2.175,2.20,r));
	float shade=1.-smoothstep(.0,.23,t.x)*(1.-smoothstep(.59,.85,abs(t.y*3.5-.3*t.x)));
	float overlap=max(1.-mask,step(.0,t.y));
	return mix(src,vec3(.904,.786,.622)*(.15+.85*shade),saturate(rings*overlap));
}

vec3 luminous(vec2 p){
	float r=length(p);
	float star=exp(-7.2*r*r)+.18*exp(-.61*r);
	float spike=(exp(-abs(p.x)*27.)+exp(-abs(p.y)*27.))*exp(-.488*r);
	return vec3(star+.19*spike);
}

void fragment(){
	vec2 screen=UV*2.-1.;
	float radius=length(screen);
	if(radius>1.0)discard;
	vec2 p=screen/magnification+sight+drift;
	float pix=.00327/magnification;
	vec2 sky=p*1.64;
	float haze=gas(sky);
	float trail=sky.x*.636+sky.y-.15;
	float mist=exp(-abs(trail+.49*haze)*1.23);
	vec3 c=vec3(.009,.018,.035)+mist*(vec3(.037,.067,.117)*haze+vec3(.078,.049,.074)*saturate((gas(sky*6.)- .34)*1.46));
	vec2 t=(p-cloud)/.282;
	float d=length(t);
	if(d<2.19){
		float f=gas(t*3.42+vec2(-4.15,8.));
		float g=gas(t*6.7+f*1.4);
		float ridge=abs(d-.51+.19*sin(atan(t.y,t.x)*2.+.54)+.61*(f-.5));
		float a=exp(-ridge*6.)*.64+.46*exp(-d*2.4);
		c+=mix(vec3(.265,.913,.974),vec3(1.,.289,.41),smoothstep(.28,.64,d+f*.23))*a*g*1.65;
		c+=luminous(t*24.)*vec3(.44,.72,.98);
	}
	c+=stars(p*57.,pix*57.)*.67;
	c+=stars(p*21.,pix*21.*1.49);
	c+=stars(p*8.2,pix*8.2*1.61)*1.23;
	vec2 duo=(p-binary)*42.;
	c+=vec3(1.,.644,.25)*luminous(duo+vec2(.878,-.64))*2.55;
	c+=vec3(.34,.68,1.)*luminous(duo-vec2(.978,-.681))*2.3;
	c=giant(c,(p-planet)/.0635);
	c*=clarity*(.937+.145*exposure);
	c*=1.-.57*pow(radius,4.);
	float r=length(screen);
	vec3 ink=focused>0?vec3(.417,.901,.767):vec3(.991,.55,.447);
	float crosshair=(1.-smoothstep(.001,.0038,min(abs(screen.x),abs(screen.y))))*smoothstep(.095,.11,r)*(1.-smoothstep(.29,.31,r));
	float circle=1.-smoothstep(.001,.004,abs(r-.093));
	float edge=1.-smoothstep(.001,.003,abs(r-.94));
	float theta=atan(screen.y,screen.x);
	float tick=smoothstep(.901,.976,cos(theta*72.))*smoothstep(.91,.925,r)*(1.-smoothstep(.94,.95,r));
	c=mix(c,ink,.55*max(max(crosshair,circle),max(tick,edge)));
	float film=1.-smoothstep(.0,.004,abs(r-.99));
	c+=vec3(.165,.199,.19)*film;
	COLOR=vec4(c,1.);
}