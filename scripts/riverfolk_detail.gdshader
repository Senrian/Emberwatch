shader_type spatial;
render_mode cull_disabled;
// One mesh material for the little objects handled by the animals.
// Vertex alpha identifies the surface, never its transparency.
varying vec3 local;
varying vec3 normal_world;
varying float group;
float hash21(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.0973,.1099));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p){
	vec2 a=floor(p),b=fract(p);
	b=b*b*(3.-2.*b);
	return mix(mix(hash21(a),hash21(a+vec2(1,0)),b.x),mix(hash21(a+vec2(0,1)),hash21(a+1.),b.x),b.y);
}
void vertex(){
	local=VERTEX;
	group=COLOR.a;
	if(group<.2){
		float tail=smoothstep(.031,.166,VERTEX.x);
		float flick=pow(max(.0,sin(TIME*2.28)),16.);
		VERTEX.z+=tail*flick*sin(TIME*21.3+VERTEX.x*22.)*.023;
	}
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 normal=normalize(normal_world);
	vec3 color=COLOR.rgb;
	float rough=.84;
	float metal=.0;
	vec2 at=local.xz+local.y*vec2(-.43,.791);
	float grit=grain(at*196.);
	float detail=1.-smoothstep(.0018,.008,length(fwidth(local)));
	if(group<.2){
		vec2 grid=local.xy*vec2(166.,213.);
		grid.x+=.5*mod(floor(grid.y),2.);
		vec2 cell=fract(grid)-.5;
		float rim=smoothstep(.245,.568,length(cell+vec2(-.051,.047)));
		float scales=(.7+hash21(floor(grid))*.351)*(.914+.18*rim);
		float mask=smoothstep(-.094,-.042,local.x)*(1.-smoothstep(.071,.117,local.x));
		color*=mix(1.,scales,detail*mask);
		float bloodline=1.-smoothstep(.001,.007,abs(local.y+.005-grit*.003));
		color=mix(color,vec3(.26,.10,.081),bloodline*mask*.43);
		float back=smoothstep(-.011,.024,local.y);
		color=mix(color,color*vec3(.52,.671,.716),back*.63);
		float silver=.5+.5*cos(394.*local.y-2.4*grit);
		color*=.783+.143*silver+.161*grit;
		rough=.319+grit*.121;
		metal=.211;
	}else if(group>.49){
		float stem=1.-smoothstep(.74,.89,group);
		float variation=grain(at*63.);
		float browning=grain(at*18.+vec2(grit*.126));
		float pore=grain(at*654.);
		float fleck=smoothstep(.68,.936,pore)*detail;
		color*=.68+.49*variation+.339*browning+.087*grit;
		vec3 cream=vec3(.83,.577,.281);
		color=mix(color,cream,fleck*.28);
		color*=1.-.31*smoothstep(.731,.81,browning+.063*pore);
		float thread=grain(local.xz*vec2(287.,311.)+local.y*17.);
		color*=1.+stem*(thread-.5)*.39;
		rough=.559+.26*stem+.12*grit;
		BACKLIGHT=color*.096;
	}else{
		float soil=grain(at*49.);
		color*=.44+.54*soil+.61*grit;
		rough=.94;
	}
	NORMAL=mat3(VIEW_MATRIX)*normal;
	ALBEDO=color;
	ROUGHNESS=rough;
	SPECULAR=.26;
	METALLIC=metal;
}
