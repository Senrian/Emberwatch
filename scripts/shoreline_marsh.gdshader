shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley;

uniform sampler2D pattern : filter_linear_mipmap, repeat_enable;
uniform float wave_clock=0.;
uniform float rain=0.;
uniform float storm=0.;
uniform float detail=1.;
varying float wet;
varying vec3 pigment;
varying float leaf;
varying float seed;

void vertex() {
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 p=VERTEX;
	float t=wave_clock;
	float m=distance(CAMERA_POSITION_WORLD,root)/(INSTANCE_CUSTOM.a*256.*detail);
	float fade=1.-smoothstep(.69,1.,m);
	float random=INSTANCE_CUSTOM.r;
	leaf=1.-step(.11,COLOR.a);
	seed=1.-step(.14,abs(COLOR.a-.61));
	float blade=max(0.,p.y-root.y);
	if(leaf>.5) {
		// Float on the same broad swell as the hull, keeping the leaves over the wave.
		float a=1.34*t+p.x*.17+p.z*.11;
		float b=.83*t+p.z*.41-p.x*.14;
		float c=dot(p.xz,vec2(.79,.25))+t*1.95;
		p.y+=.075*sin(a)+.039*sin(b)+.0125*sin(c)+.016;
		p.xz+=vec2(.012,.018)*sin(dot(root.xz,vec2(.8,.25))+t*1.7);
		NORMAL=normalize(vec3(-.012*cos(a),1.,-.016*cos(b))+NORMAL*.45);
	}else{
		float gust=.47+.32*sin(dot(p.xz,vec2(.21,.1))-t*1.73)+.15*sin(p.z*.93-t*3.51);
		float flick=sin(t*4.2+random*TAU+p.x*7.4+p.z*3.97+p.y);
		vec2 movement=(gust*vec2(.12,.059)+flick*vec2(.018,-.008))*(.57+storm);
		p.xz+=movement*blade*(blade+.18);
		p.y-=dot(movement,movement)*blade*.85;
	}
	// Fade thin stems to their roots before their tile disappears.
	VERTEX=mix(root,p,fade);
	vec3 shift=mix(vec3(.73,.846,.66),vec3(1.18,1.09,.914),INSTANCE_CUSTOM.g);
	pigment=COLOR.rgb*shift*(.63+.49*INSTANCE_CUSTOM.b);
	wet=(1.-smoothstep(-8.1,-7.42,p.y));
}

void fragment(){
	float rim=mix(.79,1.09,abs(UV.x*2.-1.));
	float line=1.-smoothstep(.005,.133,abs(UV.x-.5));
	float stem=.29+.69*smoothstep(.04,.83,UV.y);
	float rib=1.-smoothstep(.02,.11,min(UV.x,1.-UV.x));
	float flecks=texture(pattern,UV*vec2(.21,.32)).b;
	float blade=mix((rim+.12*line)*stem,.52+.27*UV.y+.105*rib,leaf);
	blade*=.849+.274*flecks;
	blade=mix(blade,.42+.31*flecks,seed);
	ALBEDO=pigment*blade*(1.-wet*.21-rain*.16);
	ROUGHNESS=mix(.76,.36,max(leaf,wet)*.71+rain*.19);
	SPECULAR=.111+.073*wet;
	BACKLIGHT=ALBEDO*(.24+.39*UV.y);
}
