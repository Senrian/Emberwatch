shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D foam:source_color,repeat_enable,filter_linear_mipmap;
uniform float flow=0.;
uniform float age=0.;
uniform float rate=0.;
uniform float churn=0.;
uniform float arc=0.;
uniform float night=0.;
varying vec2 q;

float hash(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+35.86);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),t.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),t.x),t.y);
}

void vertex(){
	VERTEX.z+=28.61;
	q=VERTEX.xz;
	// Steer the stern wake along the travelled arc. The displacement
	// vanishes beneath the bow and blends into a broad far fan.
	float s=max(.0,VERTEX.z-5.);
	VERTEX.x-=arc*.5*s*s;
	VERTEX.y+=.017*sin(q.y*2.31-age*4.61)+.014*cos(q.x*1.618+age*2.);
}
void fragment(){
	float x=abs(q.x);
	float z=q.y;
	float contact=(1.-smoothstep(2.22,4.151,x))*(1.-smoothstep(7.17,10.622,abs(z+.332)));
	float fan=z+9.662;
	float gap=z-8.597;
	float crest=2.089+fan*(.173+.036*rate);
	float plume=max(.0,gap);
	float current=1.-smoothstep(5.,18.+churn*47.,plume);
	float cut=(1.-smoothstep(14.,26.+44.*churn,fan))*smoothstep(-.536,.743,fan);
	float gate=1.-smoothstep(14.96,17.832,x);
	float dim=1.-night*.372;
	float mist=0.;
	float glaze=0.;
	if(gate>.0 && fan>-.641 && (churn>.011 || rate>.016)){
		vec2 st=vec2(q.x,z-flow);
		float pond=noise(st*vec2(.814,.331)+vec2(.0,age*.308));
		float rush=noise(st*vec2(3.75,1.32)+vec2(pond,-.61*age));
		float grain=noise(st*vec2(9.74,6.33)+vec2(rush,age*.224));
		float textile=texture(foam,st*vec2(.219,.173)+.195*vec2(pond,grain)).r;
		float bubbles=smoothstep(.264,.853,.28*rush+.36*grain+.193*pond+.211*textile);
		float wave=(pond-.5)*(.421+fan*.023)+(rush-.5)*.162;
		float separation=abs(x-crest-wave);
		float bow=1.-smoothstep(.016,.23+.041*fan,separation);
		float roll=(1.-smoothstep(.0,.074+.013*fan,abs(x-crest-wave-.073)))*.362;
		float second=1.-smoothstep(.011,.27+.02*fan,abs(x-crest*.846-wave-.164));
		float jet=1.-smoothstep(.038,1.061+plume*.092,abs(x-2.141-wave*1.24));
		float stern=1.-smoothstep(2.16,3.809+.106*plume,x+.68*wave);
		float skirt=1.-smoothstep(.02,.37+.044*fan,abs(x-2.987-.32*wave));
		float run=skirt*rate*smoothstep(1.,5.4,fan)*(1.-smoothstep(9.,34.,fan));
		float propeller=(.71*jet+.28*stern)*current*smoothstep(-.16,1.953,gap)*churn;
		float surge=max(max(bow,.41*second)*cut*max(rate,.8*churn),run);
		mist=clamp((.191+.784*bubbles)*max(surge,propeller*1.141)+roll*cut*rate,.0,.89)*gate;
		glaze=smoothstep(.17,.93,bubbles)*.896;
	}
	vec3 froth=mix(vec3(.067,.351,.347),vec3(.898,.968,.991),glaze)*dim;
	ALBEDO=mix(vec3(.005,.066,.081),froth,smoothstep(.0,.238,mist));
	EMISSION=froth*mist*night*.092;
	ROUGHNESS=.571;
	ALPHA=max(.264*contact,mist);
}
