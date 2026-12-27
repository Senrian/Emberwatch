shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://scripts/understory_wind.gdshaderinc"
uniform float wave_clock=.0;
uniform bool reed=false;
varying vec3 p;
varying vec3 top;
varying vec3 pigment;
varying float part;

void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	p=VERTEX;
	float h=VERTEX.y-base.y;
	float age=INSTANCE_CUSTOM.r;
	float leaf=INSTANCE_CUSTOM.g;
	float seed=INSTANCE_CUSTOM.b;
	vec2 xy=base.xz;
	float d=length(xy-CAMERA_POSITION_WORLD.xz);
	float profile=1.-smoothstep(.71*tree_range,tree_range,d);
	if(!reed && h>-.19){
		// Track the three surface harmonics of the northern lake.
		float a=wave_clock*1.34+xy.x*.17+xy.y*.11;
		float b=.83*wave_clock+xy.y*.41-xy.x*.14;
		float c=dot(xy,vec2(.79,.25))+wave_clock*1.95;
		vec3 fade=1.-smoothstep(vec3(157.,62.,21.),vec3(350.,166.,72.),vec3(d));
		float lift=dot(vec3(.075*sin(a),.039*sin(b),.0125*sin(c)),fade);
		VERTEX.y+=lift;
	}else if (!reed){
		VERTEX.y=base.y-INSTANCE_CUSTOM.a;
	}
	float gusting=gust(p.xz,TIME);
	VERTEX.xz+=vec2(.133,.058)*gusting*max(.0,h)*max(.0,h);
	VERTEX=mix(base,VERTEX,profile);
	top=normalize(NORMAL+vec3(.0,.19,.0));
	part=COLOR.a;
	pigment=COLOR.rgb*vec3(.87+.29*age,.79+.41*leaf,.81+.31*seed);
	pigment*=1.-climate.y*.129;
}

void fragment(){
	vec3 n=normalize(top);
	float tip=UV.y;
	vec3 color=pigment;
	float wet=climate.y;
	float shine=.466;
	if(part>.21 && part<.41){
		float a=18.*UV.x;
		float spoke=1.-smoothstep(.0,.069,abs(sin(a*.5)));
		float rib=.5+.5*cos(53.*tip+sin(a*.5)*3.);
		float secondary=(1.-smoothstep(.0,.163,abs(cos(tip*63.+sin(a)*4.))))*rib;
		float lod=1.-smoothstep(.024,.091,max(fwidth(UV.x),fwidth(tip)));
		float dye=tip*tip*.17;
		color+=vec3(.206,.296,.091)*((.54*spoke+.29*secondary)*lod+.57*dye);
		float spot=seed_at(floor(p.xz*46.));
		vec2 detail=fract(p.xz*46.)-.5;
		float dew=(1.-smoothstep(.045,.19,length(detail)))*smoothstep(.886,.984,spot);
		color+=dew*.167;
		n=normalize(n+vec3(detail.x,.0,detail.y)*dew*2.);
		shine=.662-.143*wet;
	}else if(part>.54 && part<.78){
		color*=.93+.09*cos(UV.x*38.+UV.y*.47);
		shine=.513;
	}else if(reed) {
		float rib=.5+.5*cos(51.*UV.x);
		float fleck=seed_at(floor(UV*vec2(27.,69.)));
		if(part>.89)color*=.86+.28*fleck+.071*rib;
		else color*=.857+.11*rib+.17*(1.-smoothstep(.02,.08,abs(UV.x-.5)));
		shine=.812;
	}
	ALBEDO=color;
	BACKLIGHT=color*.367;
	NORMAL=mat3(VIEW_MATRIX)*n;
	ROUGHNESS=shine;
	SPECULAR=.263;
}
