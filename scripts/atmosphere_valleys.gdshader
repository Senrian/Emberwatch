shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, blend_mix;

// The depth buffer truncates each integral at the first surface, including
// alpha-scissored foliage. No cloud cards follow or intersect the camera.
uniform sampler2D terrain_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D basins : filter_linear, repeat_disable;
uniform sampler2D eddies : filter_linear_mipmap, repeat_enable;
uniform vec4 damp_air=vec4(.0);
uniform vec4 direct_light=vec4(.0);
uniform vec3 sun_color=vec3(1.);
uniform vec2 drift=vec2(.0);
uniform float airborne=.0;
uniform int segments=8;
uniform vec4 alpine=vec4(.0);
#include "res://scripts/atmosphere_droplets.gdshaderinc"

void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}

void fragment(){
	float depth=textureLod(terrain_depth,SCREEN_UV,.0).r;
	vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	vec3 from=CAMERA_POSITION_WORLD;
	vec3 delta=mat3(INV_VIEW_MATRIX)*view.xyz/max(view.w,.000001);
	float extent=length(delta);
	vec3 dir=delta/max(.001,extent);
	float range_m=min(extent,1490.);
	float scatter=.0;
	if(damp_air.w>.0 && range_m>9. && dir.y<.48 && min(from.y,from.y+dir.y*range_m)<392.) {
		float dither=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
		float slant=mix(.62,-.74,airborne);
		float previous=.0;
		for(int j=0;j<segments;j++){
			float u=float(j+1)/float(segments);
			float end=min(range_m,mix(1490.,range_m,airborne)*u*(1.-slant*(1.-u)));
			if(previous>=end)break;
			float span=end-previous;
			float distance_m=previous+span*(.438+.124*dither);
			previous=end;
			vec3 p=from+dir*distance_m;
			vec4 basin=textureLod(basins,p.xz/6144.+.5,.0);
			float bottom=basin.r*510.-8.;
			float humidity=basin.g;
			vec2 q=p.xz*.000961+drift+vec2(.00043,-.00141)*p.y;
			vec2 cloud=textureLod(eddies,q,1.15).rg;
			float variable=dot(cloud,vec2(.646,.537))-.123;
			float band=bottom+5.2+11.2*humidity+7.2*(cloud.g-.5);
			float height=5.3+13.0*humidity;
			float thickness=height+.287*abs(dir.y)*span;
			float dz=(p.y-band)/thickness;
			float density=exp2(-1.39*dz*dz)*height/thickness;
			float pockets=smoothstep(.17,.91,variable)*.917+.126;
			// Mute detached wisps over the open sea and outside the survey.
			float border=1.-smoothstep(2622.,3072.,max(abs(p.x),abs(p.z)));
			float veil=humidity*pockets*density*border;
			scatter+=span*veil*smoothstep(4.,53.,distance_m);
		}
	}
	float mu=max(.0,dot(dir,direct_light.xyz));
	float glint=mu*mu*mu*(.445+.555*pow(mu,16.))*direct_light.w;
	float optical=scatter*damp_air.w;
	// A thinner bank of cloud breaks around the snowline. Integrate only the
	// piece of the view ray that is inside its finite altitude range.
	float vapor=.0;
	float hit=min(4120.,extent);
	if(alpine.w>.0 && hit>84. && max(from.y,from.y+dir.y*hit)>131. && min(from.y,from.y+dir.y*hit)<506.){
		float rise=abs(dir.y)>.00001?dir.y:.00001;
		vec2 cross_section=(vec2(131.,506.)-from.y)/rise;
		float start=clamp(min(cross_section.x,cross_section.y),.0,hit);
		float stop=clamp(max(cross_section.x,cross_section.y),.0,hit);
		float span=(stop-start)*.25;
		for(int j=0;j<4;j++){
			float range_s=start+span*(float(j)+.5);
			vec3 p=from+range_s*dir;
			vec2 atlas=p.xz/6144.+.5;
			float foothill=textureLod(basins,atlas,.0).r*510.-8.;
			vec2 q=p.xz*.000323+drift*.583+vec2(.000253,-.000214)*p.y;
			vec2 eddy=textureLod(eddies,q,1.21).rg;
			float shelf=232.+50.*eddy.y+clamp(-p.z*.037,.0,147.);
			float breadth=31.+18.*eddy.x+.28*abs(rise)*span;
			float dy=(p.y-shelf)/breadth;
			float region=smoothstep(56.,172.,foothill)*(1.-smoothstep(337.,481.,foothill));
			float field=smoothstep(.348,.886,dot(eddy,vec2(.537,.463)));
			float frozen=region*field*exp2(-2.16*dy*dy)/breadth;
			vapor+=frozen*span*smoothstep(27.,182.,range_s);
		}
	}
	float cloud=vapor*alpine.w;
	float a=1.-exp(-optical);
	float b=1.-exp(-cloud);
	float alpha=a+(1.-a)*b;
	vec3 color=(damp_air.xyz+sun_color*glint)*a;
	color+=(alpine.xyz+sun_color*glint*.423)*b*(1.-a);
	if(precipitation.w>.001 && dir.y<.719 && extent>176.){
		float shaft=rainshaft(dir,from,extent)*precipitation.w;
		color+=precipitation.xyz*(1.-alpha)*shaft;
		alpha+=(1.-alpha)*shaft;
	}
	if(antisolar.w>.0){
		vec4 arc=diffraction(dir,from,extent);
		color=color*(1.-arc.a)+arc.rgb;
		alpha+=(1.-alpha)*arc.a;
	}
	ALBEDO=color/max(alpha,.00001);
	ALPHA=alpha;
}
