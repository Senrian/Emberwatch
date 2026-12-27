shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D ripple: hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_stone: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 traveler=vec3(1000.);
varying vec3 p;
varying vec3 world;
varying float source;
varying vec3 face;
void vertex(){
	p=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	source=COLOR.r;
	face=NORMAL;
	vec2 wave=p.xz*vec2(1.91,2.8)+vec2(1.7,-1.97)*TIME;
	VERTEX.y+=.009*sin(wave.x)*sin(wave.y);
}
void fragment(){
	bool fall=source>.5;
	vec2 bed=fall?vec2(p.x,p.y-p.z*.67):p.xz;
	vec2 t=fall?vec2(.017,.916):vec2(.013,-.031);
	vec2 uv=bed*(fall?vec2(.82,.324):vec2(.28,.28));
	vec2 a=texture(ripple,uv+t*TIME).xy-.5;
	vec2 b=texture(ripple,uv.yx*.68+t.yx*TIME*-.59).yx-.5;
	vec2 wobble=a+b;
	float spring=length(p.xz-vec2(-1.81,-3.99));
	float ripples=cos(spring*11.-TIME*4.3)*exp(-spring*.41);
	float seat=length(world.xz-traveler.xz);
	float rings=cos(seat*12.7-TIME*3.59)*exp(-1.04*seat);
	rings*=1.-smoothstep(1.,2.,abs(world.y-traveler.y));
	vec2 dir=(p.xz+vec2(1.81,3.99))/max(spring,.001);
	wobble+=dir*.33*ripples+vec2(.37,.17)*rings;
	vec3 gravel=texture(floor_stone,bed*.254+wobble*.054).rgb;
	float minerals=smoothstep(.107,.348,gravel.g);
	float depth=1.-smoothstep(.29,.993,UV.y+.071*wobble.y);
	float calcium=smoothstep(.89,1.02,UV.y+.121*a.x);
	float fresh=exp(-1.4*spring)*(.61+.32*sin(spring*16.-TIME*2.68));
	vec3 pale=vec3(.316,.628,.498);
	vec3 blue=vec3(.014,.254,.266);
	vec3 white=vec3(.748,.887,.846);
	vec2 warp=(bed+wobble*.23)*vec2(6.1,6.7);
	float caustics=abs(sin(warp.x+.41*TIME)+sin(warp.y-.66*TIME)+.53*sin(warp.y-.46*warp.x));
	float glow=(1.-smoothstep(.04,.27,caustics))*(.19+minerals*.84);
	vec3 water=mix(pale,blue,depth);
	vec3 colour=water*(.76+.33*minerals+.29*glow);
	if(fall){
		float stream=sin(UV.x*38.61)+cos(UV.x*17.1)+.4*sin(UV.x*87.9);
		if(stream<-.86+.42*UV.y+1.47*a.x){ discard; }
		float strands=.5+.5*sin(p.x*73.+6.*b.x+TIME*.62);
		colour=mix(water,white,.39+.38*strands+.219*a.x);
		colour*=.74+.27*UV.y;
	}else{
		colour=mix(colour,white,clamp(.59*calcium+fresh+glow*.088,.0,.76));
	}
	ALBEDO=colour;
	ROUGHNESS=fall?.259:.106+.134*fresh;
	SPECULAR=.68;
	METALLIC=.042;
	RIM=.077;
	BACKLIGHT=colour*.11;
	vec3 normal=fall?normalize(vec3(.0,abs(face.y),abs(face.z))):vec3(.0,1.,.0);
	NORMAL=mat3(VIEW_MATRIX)*normalize(normal+vec3(wobble.x,.0,wobble.y)*.379);
}
