shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrain : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 bounds;
uniform bool flue=false;
uniform float clock=0.;
uniform float night=0.;
uniform float power=1.;
uniform vec2 breeze=vec2(1.,-.216);
uniform float density=1.;
varying vec3 local;
varying vec3 origin;
void vertex(){
	local=VERTEX;
	origin=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
}
void fragment(){
	vec3 from_eye=origin+local-CAMERA_POSITION_WORLD;
	vec3 forward=normalize(from_eye+vec3(.00001));
	vec3 crossing=(sign(forward)*bounds*.5-local)/(forward+vec3(.0000001));
	float span=min(crossing.x,min(crossing.y,crossing.z));
	float z=textureLod(terrain,SCREEN_UV,0.).r;
	vec4 floor_p=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float ground=-floor_p.z/max(.000001,floor_p.w)/max(.1,VIEW.z);
	span=min(span,ground-length(from_eye));
	if(span<.001){discard;}
	float haze=0.;
	float hot=0.;
	float texture_edge=0.;
	float drift=clock*(flue?.16:.033);
	float per=1./14.;
	float size=span*per/bounds.y;
	vec3 start=local/bounds.y+vec3(0.,.5,.0);
	for(int j=0;j<14;j++){
		vec3 q=start+forward*((float(j)+.5)*size);
		float v=clamp(q.y,0.,1.);
		float phase=v-drift;
		vec2 current=q.xz+breeze*(v*v*(flue?.226:.184));
		current.x+=sin(phase*17.3)*v*.031;
		current.y+=cos(phase*22.3)*v*.021;
		vec4 n=textureLod(turbulence,vec2(current.x*1.176+current.y*.437,phase)*.76,.48);
		vec4 m=textureLod(turbulence,vec2(current.y-current.x*.23,phase+current.x)*2.66,1.);
		float radius=(flue?.019:.028)+v*(flue?.117:.138);
		float wobble=(n.r-.5)*.197+(m.g-.5)*.156+(.5-n.g)*.11;
		float radial=length(current)/radius-wobble;
		float wrap=(1.-smoothstep(.22,1.094,radial))*(1.-smoothstep(.457,.971,v));
		wrap*=smoothstep(.003,.048,v)*(.42+n.b*.7+.35*m.r);
		haze+=wrap*size;
		hot+=wrap*size*exp(-v*8.7)*(1.+m.g);
		texture_edge+=wrap*size*n.r;
	}
	float cover=1.-exp(-haze*density*(flue?9.:28.));
	float relative=local.y/bounds.y+.5;
	vec3 body=mix(vec3(.046,.037,.032),vec3(.32,.344,.332),smoothstep(.32,.84,relative));
	body=mix(body,vec3(.098,.127,.184),night);
	if(flue){body=mix(vec3(.533,.596,.643),vec3(.111,.166,.23),night);}
	body*=.79+1.017*texture_edge/max(.0001,haze);
	float fire=min(1.,hot*35.);
	if(!flue){
		float ember=1.-smoothstep(.046,.21,relative);
		float pulse=.754+.151*sin(clock*5.61)+.128*sin(clock*6.979+1.073);
		body+=mix(vec3(.74,.131,.017),vec3(1.32,.307,.038),night)*fire*(.491+ember);
		body+=vec3(3.792,.791,.048)*pulse*ember*fire;
		cover=min(1.,cover+ember*fire*.31);
	}
	ALBEDO=body;
	ALPHA=cover*power*(flue?.552:.973);
}
