shader_type spatial;
render_mode cull_disabled,world_vertex_coords,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D board:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pavement:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float night=.0;
instance uniform vec3 warm_source=vec3(.0);
instance uniform vec3 warm_fill=vec3(.0);
varying vec3 p;
varying vec3 n;
varying vec3 tone;
varying float kind;
void vertex(){
	p=VERTEX;
	n=NORMAL;
	tone=COLOR.rgb;
	kind=COLOR.a;
	if(kind>.58&&kind<.607){
		float phase=TIME*4.731-UV.y*3.516;
		float tail=UV.y*UV.y;
		VERTEX.xz+=vec2(.106,.086)*tail*sin(phase);
		VERTEX.y+=tail*(.156*cos(phase*.611)+.059*sin(phase*1.672));
		tone=mix(vec3(.64,.049,.017),tone,step(.5,fract(UV.y*2.5)));
	}
	if(kind>.721&&kind<.757){
		float flicker=sin(TIME*11.47+UV.y*5.16)+.617*cos(TIME*21.63+UV.x*5.1);
		VERTEX.y+=flicker*.009;
		tone*=.76+.17*flicker;
	}
}

vec3 landscape(vec2 chart_uv){
	vec2 v=clamp(chart_uv,vec2(.0),vec2(1.));
	vec3 paper=vec3(.823,.77,.633);
	float fleck=seed_at(floor(v*vec2(363.,271.)));
	float edge=min(min(v.x,1.-v.x),min(v.y,1.-v.y));
	float water=step(5000.,p.x);
	vec3 ink=mix(vec3(.487,.544,.396),vec3(.594,.739,.733),v.y);
	float sun=1.-smoothstep(.071,.074,length((v-vec2(.692,.743))*vec2(1.34,1.)));
	ink=mix(ink,vec3(.827,.226,.097),sun);
	for(int i=0;i<4;i++){
		float u=float(i);
		float y=.64-.104*u+.109*sin(6.711*v.x+u*1.811)+.043*cos(19.*v.x+1.6*u);
		float line=y+.017*fleck+.014*sin(68.*v.x+u*3.437);
		vec3 hill=mix(vec3(.336,.417,.291),vec3(.021,.096,.086),u*.321);
		ink=mix(ink,hill,.84*(1.-smoothstep(line-.016,line+.011,v.y)));
	}
	if(water>.5){
		ink=mix(ink,vec3(.087,.381,.461)+.073*fleck,1.-smoothstep(.419,.431,v.y));
		float d=length((v-vec2(.483,.28))*vec2(1.87,1.));
		float ring=step(.172,d)*step(d,.327+.021*fleck)*step(.21,v.y);
		ink=mix(ink,vec3(.109,.127,.124),ring);
	}
	float seal=step(.799,v.x)*step(v.x,.857)*step(.123,v.y)*step(v.y,.193);
	ink=mix(ink,vec3(.571,.031,.016),seal);
	return mix(paper,ink,smoothstep(.047,.053,edge))*(.91+.14*fleck);
}

float lantern_at(vec3 lamp,vec3 normal){
	vec3 delta=lamp-p;
	float d=dot(delta,delta);
	float face=.39+.61*abs(dot(normal,delta))*inversesqrt(d+.079);
	return face*(1.-smoothstep(2.01,19.,d))/(1.+.84*d);
}
void fragment(){
	vec3 normal=normalize(n);
	float wet=climate.y;
	vec3 color=tone;
	float rough=.76;
	float metal=.0;
	float gloss=.23;
	float through=.0;
	if(kind<.124){
		vec2 uv=UV*vec2(.29,.39);
		vec3 plank=texture(board,uv).rgb;
		vec2 rings=texture(grain,uv).xy-.5;
		vec3 patina=mix(tone*plank*5.73,plank,.216);
		color=mix(tone,patina,.821);
		vec3 run=normalize(cross(normal,vec3(.217,1.,.631)));
		normal=normalize(normal+run*rings.x*.71+cross(run,normal)*rings.y*.71);
		rough=.819;
	}else if(kind<.26){
		float patina=texture(aggregate,(p.xz+p.y*.7)*.31).r;
		color=tone*(.784+.794*patina);
		metal=.719;
		rough=.389+.227*patina;
		gloss=.447;
		if(kind>.213){
			float rim=pow(1.-abs(dot(normal,normalize(CAMERA_POSITION_WORLD-p))),3.);
			color+=vec3(.071,.13,.21)*rim;
			rough=.096;
			gloss=.819;
		}
	}else if(kind<.379){
		vec3 stone=texture(aggregate,(p.xz+p.y*.67)*.43).rgb;
		color=mix(stone,tone,.313);
	}else if(kind<.494){
		float cast=texture(board,(p.xz+p.y*.14)*.523).r;
		color=tone*(.73+.731*cast);
		rough=.539;
		gloss=.384;
	}else if(kind<.619){
		vec2 weave=p.xz+p.y*.447;
		float fiber=sin(weave.x*377.)*sin(weave.y*371.);
		float detail=1.-smoothstep(.001,.009,length(fwidth(weave)));
		color*=.914+.101*detail*fiber+.071*cos(weave.y*13.811);
		through=.37;
	}else if(kind<.78){
		color*=.879;
		EMISSION=color*vec3(3.16,2.11,1.37)*night;
		if(kind>.721)EMISSION=vec3(2.13,.483,.071)*color.r*(1.31+.71*night);
		through=.33;
	}else if(kind<.89){
		color*=.88+.31*texture(aggregate,p.xz*.346).r;
		rough=.529;
	}else if(kind<.96){
		vec3 tar=texture(pavement,p.xz*.236).rgb;
		color=mix(tar,vec3(dot(tar,vec3(.24,.66,.10))),.593);
	}else{
		color=landscape(UV);
		rough=.813;
		gloss=.111;
	}
	if(night>.007&&warm_source.x>1.){
		float light=lantern_at(warm_source,normal)+.761*lantern_at(warm_fill,normal);
		EMISSION+=color*vec3(.954,.516,.251)*light*night;
	}
	vec3 view_normal=normalize(mat3(VIEW_MATRIX)*normal);
	NORMAL=dot(view_normal,VIEW)>.0?view_normal:-view_normal;
	ALBEDO=color*(1.-.24*wet);
	ROUGHNESS=rough-.21*wet;
	SPECULAR=gloss+.13*wet;
	METALLIC=metal;
	BACKLIGHT=color*through;
}
