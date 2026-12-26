shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Anatomical UVs keep the grain on the feathers as each joint turns.
float speck(vec2 p) {
	vec3 h=fract(p.xyx*vec3(.103,.273,.119));
	h+=dot(h,h.zxy+21.16);
	return fract((h.x+h.z)*h.y);
}
float down(vec2 v) {
	vec2 i=floor(v);
	vec2 x=fract(v);
	x=x*x*(3.-2.*x);
	return mix(mix(speck(i),speck(i+vec2(1.,0.)),x.x),
		mix(speck(i+vec2(0.,1.)),speck(i+vec2(1.)),x.x),x.y);
}
void fragment(){
	if(dot(NORMAL,VIEW)<0.) NORMAL=-NORMAL;
	float region=UV2.x;
	float kind=UV2.y;
	vec3 c=COLOR.rgb;
	float facing=clamp(dot(NORMAL,VIEW),0.,1.);
	float gloss=.25;
	float rough=.82;
	if(region<.5 || region>5.5){
		bool head=region>5.5 && region<6.5;
		bool neck=region>6.5 && region<7.5;
		vec2 v=UV*(head?vec2(28.,15.):(neck?vec2(19.,21.):vec2(37.,17.)));
		vec2 warp=vec2(down(v*.36),down(v*.69+14.));
		v+=warp*.71;
		float far=1.-smoothstep(.09,.59,length(fwidth(v)));
		float tiny=1.-smoothstep(.02,.16,length(fwidth(v)));
		float flute=down(vec2(v.x*8.6+sin(1.9*v.y)*.34,v.y*1.22));
		v.x+=.5*mod(floor(v.y),2.);
		vec2 st=fract(v)-.5;
		float shape=1.-smoothstep(.18,.53,length(st*vec2(1.,.79)));
		float fleck=speck(floor(v));
		float edge=fract(v.y+.94*st.x*st.x);
		float dark=smoothstep(.77,.99,edge);
		c*=1.+(.21*(warp.x-.5)+.16*(fleck-.5)*shape-.13*dark)*far;
		c*=1.+.65*(flute-.5)*tiny;
		float grain=down(UV*vec2(123.1,61.3)+warp*3.3);
		c*=1.+.37*(grain-.5)*far;
		if(kind>2.5 && kind<3.5 && !head) {
			// Buff-fringed body feathers on the female mallard.
			float center=smoothstep(.16,.79,shape)*(.37+.53*fleck);
			c*=1.-.73*center*far;
			c+=vec3(.049,.032,.009)*dark*far;
		}
		if(head){
			float h=cos(UV.x*6.2831853);
			float z=UV.y*2.41-1.25;
			float feather=(warp.y-.5)*.061+(flute-.5)*.063*tiny;
			float trail=h-.194-.102*z+feather;
			float band=1.-smoothstep(.12,.234,abs(trail));
			float white=1.-smoothstep(.081,.19,abs(trail-.31));
			if(kind<.5){
				float nape=smoothstep(.01,.64,z)*smoothstep(-.41,.22,h);
				c=mix(c,vec3(.47,.237,.053)*(.59+.78*flute),nape*.83);
			} else if(kind<1.5) {
				c=mix(c,vec3(.009,.015,.026),band*smoothstep(-.86,-.53,z));
			} else if(kind<2.5){
				float teal=1.-facing;
				c*=mix(vec3(.78,1.08,.96),vec3(.69,.91,1.81),teal);
				gloss=.23;
				rough=.63;
			} else if(kind<3.5) {
				c=mix(c,vec3(.052,.022,.014),band);
				c=mix(c,vec3(.61,.406,.197),.74*white);
			} else {
				float eye=1.-smoothstep(.119,.273,abs(trail));
				c=mix(c,vec3(.011,.041,.06),eye);
				float cheek=length(vec2((z-.77)*2.56,(h+.39-.28*z+feather)*4.44));
				c=mix(c,vec3(.69,.64,.51)*(.81+.27*flute),1.-smoothstep(.72,1.18,cheek));
				float small=smoothstep(.37,.69,h)*step(.41,fleck)*shape;
				c+=vec3(.008,.196,.248)*small*far;
			}
		}
		if(neck && kind>1.5 && kind<2.5){
			float border=1.-smoothstep(.034,.064,abs(UV.y-.568+(flute-.5)*.024));
			c=mix(vec3(.15,.039,.016),vec3(.004,.065,.037),smoothstep(.51,.61,UV.y));
			c=mix(c,vec3(.86,.84,.72),border)*(.89+flute*.21);
		}
		if(neck && kind>.5 && kind<1.5) {
			float collar=abs(abs(UV.x-.5)-.068);
			float dashes=1.-smoothstep(.012,.033,collar+.008*warp.y);
			dashes*=smoothstep(.22,.41,fract(4.72*UV.y+warp.x*.62))*(1.-UV.y);
			c=mix(c,vec3(.027,.036,.049),dashes*.94);
		}
	} else if(region<1.5){
		float u=abs(UV.x-.5);
		float t=(UV.y-u*.296)*181.;
		float fade=1.-smoothstep(.57,3.2,fwidth(t));
		float shaft=1.-smoothstep(.008,.035+fwidth(u),u);
		float barbs=sin(t+sin(t*.103))+sin(t*1.73)*.56;
		c*=.95-.28*u+.137*barbs*fade;
		c+=vec3(.034,.024,.016)*shaft*(1.-UV.y)*fade;
		c*=.82+.19*smoothstep(.17,.81,UV.y);
		if(kind>3.5 && c.b>c.r*1.65) {
			float spot=1.-smoothstep(.04,.17,length(vec2(u,UV.y-.73)));
			c+=vec3(.001,.112,.212)*spot;
		}
		rough=.76;
	} else if(region<2.5){
		c*=.87+.13*smoothstep(.05,.86,UV.y);
		rough=.48;
		gloss=.29;
	} else if(region<3.5){
		rough=.32;
		gloss=.22;
	} else if(region<4.5){
		c*=.93+.065*sin(UV.y*121.)*(1.-smoothstep(.08,.15,fwidth(UV.y)));
		rough=.69;
	} else {
		EMISSION=c*.46;
	}
	ALBEDO=c;
	ROUGHNESS=rough;
	SPECULAR=gloss;
	BACKLIGHT=c*(region<1.5?.096:.016);
}
