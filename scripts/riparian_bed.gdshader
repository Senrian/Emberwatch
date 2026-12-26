shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_burley;
#include "res://scripts/understory_wind.gdshaderinc"
uniform bool drift=false;
uniform vec4 clearing;
uniform vec4 brush;
uniform vec2 trailing;
uniform sampler2D basin:filter_linear,repeat_disable;
uniform vec4 grid;
varying float density;
varying float shade;
varying float dry;
varying float wear;
varying vec3 normal_world;
varying vec3 unbent;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	vec3 delta=VERTEX-base;
	unbent=delta;
	float dist=distance(base,CAMERA_POSITION_WORLD);
	float seed=seed_at(base.zx);
	float limit=tree_range*(drift?.41+.13*seed:.73+.37*seed);
	density=1.-smoothstep(.77*limit,limit,dist);
	normal_world=NORMAL;
	float mask=smoothstep(-.06,.47,delta.y);
	if(drift) {
		vec4 field=textureLod(basin,(VERTEX.xz-grid.xy+.5)/grid.zw,0.);
		VERTEX.y=field.x+.011+delta.y;
		wear=.0;
		dry=seed;
		shade=.78+.33*seed;
		VERTEX.y+=.004*max(.0,gust(VERTEX.xz,TIME))*UV.y;
	} else {
		wear=winter(base);
		float bend=delta.y*mask;
		float wind=gust(VERTEX.xz,TIME);
		float ripple=sin(VERTEX.x*2.63+VERTEX.z*1.37-TIME*3.07+seed);
		VERTEX.xz+=vec2(.119,.055)*bend*wind;
		// The stem and the rounded seed head are separate sections with
		// independent UVs. Flex their shared rings by physical height.
		VERTEX.xz+=vec2(.019,-.024)*ripple*bend*smoothstep(.02,.48,delta.y);
		shade=mix(.41,1.14,smoothstep(-.02,.31,delta.y))*(.74+.37*seed);
		dry=.63*smoothstep(.19,.91,seed)+.26*wear;
	}
	vec2 to_player=base.xz-brush.xz;
	if(dot(to_player,to_player)<5.29 && abs(base.y-brush.y)<1.36){
		vec2 wake=trailing-brush.xz;
		float along=clamp(dot(to_player,wake)/max(.001,dot(wake,wake)),.0,1.);
		vec2 d=to_player-wake*along;
		float push=(1.-smoothstep(.091,.674,length(d)))*(1.-.62*along);
		vec2 apart=normalize(d+.36*delta.xz-.14*wake+vec2(.001,.0));
		if(drift){
			float toss=push*brush.w;
			VERTEX.y+=toss*(.064+.037*UV.y)*(.61+.33*sin(TIME*6.3+13.1*seed));
			VERTEX.xz+=toss*apart*.051;
		} else {
			float bend=push*mask;
			VERTEX.xz+=apart*(.45+.17*brush.w)*bend*delta.y;
			VERTEX.y-=bend*bend*.228*delta.y;
		}
	}
	if(dot(clearing.zw,clearing.zw)>.1){
		vec2 relative=base.xz-clearing.xy;
		vec2 q=vec2(relative.x*clearing.z-relative.y*clearing.w,relative.x*clearing.w+relative.y*clearing.z);
		if((abs(q.x)<4.26 && q.y> -3.92 && q.y<4.33) || (abs(q.x)<1.87 && q.y>3.12 && q.y<6.58)) density=0.;
	}
	if(density<=.0)VERTEX=base;
}
void fragment(){
	if(density<1. && threshold(FRAGCOORD.xy)>density)discard;
	vec3 n=mat3(VIEW_MATRIX)*normalize(normal_world);
	NORMAL=dot(n,VIEW)>.0?n:-n;
	vec3 c=COLOR.rgb;
	float u=abs(UV.x-.5);
	float vein=1.-smoothstep(.016,.037+fwidth(u),u);
	float rib=UV.y*8.93-u*1.56;
	float fine=1.-smoothstep(.12,.63,fwidth(rib));
	float side=1.-smoothstep(.026,.094+fwidth(rib),abs(fract(rib)-.5));
	float silk=(.047*sin(UV.y*27.-6.3*u)+.137*side)*fine+.26*vein;
	float fringe=.71+.29*smoothstep(.0,.77,UV.y);
	// Madder brown cattail seeds catch the light on the outside of
	// the cylindrical spike. Keep the changing nap below pixel scale.
	if(!drift && c.r>c.g*1.78 && c.g>c.b*1.33){
		vec2 fuzz=vec2(unbent.x+.796*unbent.z,unbent.y)*462.;
		float visibility=1.-smoothstep(.39,2.87,length(fwidth(fuzz)));
		float hair=seed_at(floor(fuzz));
		c=mix(c,vec3(.091,.048,.025),.53);
		c*=1.+visibility*(.82*hair-.41);
		fringe=.95;
		silk=.0;
	}
	float intensity=dot(c,vec3(.51,.41,.08));
	float green=smoothstep(-.01,.12,c.g-c.r);
	vec3 straw=intensity*vec3(1.28,.813,.41);
	c=mix(c,straw,green*dry);
	c*=clamp(fringe+silk,.51,1.23);
	ALBEDO=c*shade*(1.-.24*climate.y);
	ALBEDO=mix(ALBEDO,vec3(.459,.51,.54),.38*wear*max(.0,normal_world.y));
	BACKLIGHT=c*(drift?.04:.35);
	ROUGHNESS=.79-.21*climate.y;
	SPECULAR=.169;
}
