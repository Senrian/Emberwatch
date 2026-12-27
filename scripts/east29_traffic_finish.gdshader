shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// UV.x carries a finish code. UV.y identifies the side of a flashing lamp.
// Paint is shared by both LODs, only dynamic lamps require a state change.
uniform float wet = 0.;
uniform float night = 0.;
instance uniform vec4 paint = vec4(1.);
instance uniform vec4 livery = vec4(.0);
instance uniform vec4 lights = vec4(.0,1.,.0,.0);
instance uniform vec2 sweep=vec2(.0);
varying vec3 panel;
varying vec3 axis;

float grain(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	int code=int(UV.x+.5);
	if(code==86 || code==87 || code==88){
		float c=cos(sweep.y),s=sin(sweep.y);
		mat2 turn=mat2(vec2(c,s),vec2(-s,c));
		vec2 p=turn*VERTEX.xy+vec2(sweep.x,.0);
		NORMAL.xy=turn*NORMAL.xy;
		if(code==88){
			vec3 base=vec3(p.x,1.211,-2.238);
			vec3 rise=vec3(.0,.9219,.3874);
			vec3 outwards=vec3(.0,.3874,-.9219);
			VERTEX=base+rise*p.y+outwards*(.009+VERTEX.z);
			NORMAL=vec3(NORMAL.x,.0,.0)+rise*NORMAL.y+outwards*NORMAL.z;
		}else if(code==86){
			float t=clamp((p.y+.026)/.902,.0,1.);
			float u=p.x/mix(.829,.681,t);
			float h=1.-u*u;
			float y=mix(.89+.037*h,1.423+.066*h,t);
			float z=mix(-1.278,-.561,t)-.075*h;
			VERTEX=vec3(p.x,y,z)+vec3(.0,.785,-.619)*(.007+VERTEX.z);
			NORMAL=vec3(NORMAL.x,.62*NORMAL.y+.785*NORMAL.z,.785*NORMAL.y-.62*NORMAL.z);
		}else{
			float y=p.y+1.108;
			float h=.143*(1.-pow(abs(p.x/1.196),3.341))-.036*(y-1.);
			VERTEX=vec3(p.x,y,-5.015-h+VERTEX.z);
		}
	}
	panel=VERTEX;
	vec3 n=abs(NORMAL);
	axis=n*n*n*n;
	axis/=max(dot(axis,vec3(1.)),.001);
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 c=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	int f=int(UV.x+.5);
	float rough=.559;
	float metal=.0;
	float coat=.0;
	vec2 p=panel.xy*axis.z+panel.xz*axis.y+panel.zy*axis.x;
	float near_detail=1.-smoothstep(4.8,21.,length(VERTEX));
	float seed=grain(floor(p*687.));
	float speck=(seed-.5)*near_detail;
	if(f==70 || f==73){
		if(f==70)c*=paint.rgb;
		else if(livery.a>.5 && COLOR.g>COLOR.r*1.81 && COLOR.g>COLOR.b*1.14){
			c=livery.rgb*clamp(COLOR.g*1.912,.31,1.3);
		}
		float spray=(1.-smoothstep(.084,.618,panel.y))*(1.-axis.y);
		c*=1.+.038*speck;
		float mud=1.-paint.a;
		c=mix(c,vec3(.16,.122,.091),spray*(.116+.137*speck+mud*(.62+.37*speck)));
		rough=.286+spray*(.15+mud*.35)+speck*.062-wet*.124;
		metal=f==70?.416:.19;
		coat=.421+wet*.326;
	} else if(f==2 || f==84){
		c*=.994+.12*speck;
		rough=(f==2?.227:.356)+.048*speck-wet*.067;
		metal=.768;
		coat=.144;
	} else if(f==72){
		float radius=length(panel.yz);
		float phase=atan(panel.y,panel.z)*38.197+abs(panel.x)*48.;
		float tread=smoothstep(.77,.886,sin(phase))*near_detail*step(.213,radius)*(1.-axis.x);
		c*=1.-.56*tread+.14*speck;
		rough=.798-wet*.369-.17*tread;
	} else if(f==74 || f==75 || f==76 || f==77 || f==83 || f==81 || f==89){
		float power=.0;
		if(f==75)power=.62*min(lights.y,1.)+lights.x*4.69;
		if(f==81 && lights.w<-.5 && panel.z>2.1){
			// White reverse inserts sit inboard of the red rings.
			float d=length(vec2(abs(panel.x)-.598,panel.y-.896));
			float bulb=1.-smoothstep(.022,.032,d);
			c=mix(c,vec3(.81,.921,1.),bulb);
			power=bulb*4.45;
		}
		if(f==76)power=(.78+night*2.96)*lights.y;
		if(f==74)power=.046+night*.422;
		if(f==77)power=max(step(.5,UV.y*lights.z),step(1.5,abs(lights.z)))*step(.02,sin(TIME*7.921))*4.3;
		if(f==83)power=lights.w*step(.0,sin(TIME*19.)*UV.y)*step(-.29,sin(TIME*47.))*8.1;
		if(f==89)power=.44+5.11*pow(max(.0,sin(TIME*8.43+panel.x*3.0)),7.);
		EMISSION=c*power;
		rough=.159;
		metal=.246;
		coat=.713;
	} else if(f==78 || f==4 || f==5 || f==10){
		float twill=sin(641.*p.x)*sin(619.*p.y)*near_detail;
		c*=1.+.157*speck+.089*twill;
		rough=(f==5?.534:.831)+.061*speck;
	} else if(f==80){
		float holes=smoothstep(.29,.44,length(fract(p*71.)-.5));
		c*=mix(.688,.217+.783*holes,near_detail);
		rough=.48;
		metal=.521;
	} else if(f==85 || f==8){
		float dots=smoothstep(.18,.413,length(fract(p*127.)-.5));
		c*=1.-dots*.173*near_detail;
		EMISSION=c*(f==8?.252+1.773*night:.923);
		rough=.262;
	} else if(f==1){
		c*=1.+.23*speck+.104*sin(panel.z*149.+sin(panel.x*15.));
		rough=.698-wet*.308;
	} else if(f==19 || f==7){
		c*=1.+.186*speck;
		rough=.557-wet*.271;
	} else {
		c*=1.+.062*speck;
		rough=f==82?.78:.515-.177*wet;
	}
	ALBEDO=max(c,vec3(.00061));
	ROUGHNESS=rough;
	METALLIC=metal;
	CLEARCOAT=coat;
	CLEARCOAT_ROUGHNESS=.192;
}
