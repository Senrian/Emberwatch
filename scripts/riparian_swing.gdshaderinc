#include "res://scripts/understory_wind.gdshaderinc"
// The bark of every whip and its leaves share this displacement. The
// hanging tip swings farther than the crown above it and lags the gust.
uniform vec4 brush;
uniform vec2 trailing;
vec3 windward(vec3 p, vec3 tree, float reach, float time) {
	float crown=smoothstep(.34,5.7,p.y-tree.y);
	float wave=gust(p.xz,time-.37*reach);
	float sway=sin(.51*p.x+.43*p.z-2.31*time+.48*reach);
	float tip=reach*(.123+.162*reach);
	vec2 shift=vec2(.994,.43)*((.086*crown+tip)*wave);
	shift+=vec2(.38,-.96)*(tip*.37*sway*(.86+.61*climate.x));
	vec2 toward=p.xz-brush.xz;
	float clearance=abs(p.y-brush.y-1.29);
	if(reach>.12 && dot(toward,toward)<1.91 && clearance<1.08) {
		vec2 wake=trailing-brush.xz;
		vec2 d=toward-wake*clamp(dot(toward,wake)/max(.001,dot(wake,wake)),.0,1.);
		float force=(1.-smoothstep(.11,.83,length(d)))*(1.-smoothstep(.52,1.07,clearance));
		shift+=normalize(d-wake*.21+vec2(.001,.0))*force*reach*(.39+.21*brush.w);
	}
	return vec3(shift.x,.11*length(shift)*reach,shift.y);
}


uniform sampler2D basin:filter_linear,repeat_disable;
uniform vec4 grid;
vec3 shore_contact(vec3 p, vec3 tree, float reach, float time) {
	// Only exposed roots and the lowest pendant twigs query the survey.
	// A shared height correction keeps each leaf on its supporting stem.
	float height=p.y-tree.y;
	if(height>1.46)return p;
	if(reach<.01 && height>.49)return p;
	vec4 ground=textureLod(basin,(p.xz-grid.xy+.5)/grid.zw,0.);
	if(reach<.01){
		p.y+=clamp(ground.x-tree.y,-.39,.39)*(1.-smoothstep(.03,.49,height));
	} else if(ground.y<.68) {
		float tail=smoothstep(.43,.92,reach)*(1.-smoothstep(.09,1.42,height));
		float lift=.053+.071*sin(p.x*.83+p.z*.696-time*2.17);
		float wet=max(ground.z+lift,ground.x-.014);
		float tip=p.y-tail*clamp(tree.y-ground.z,.0,1.21);
		float settled=max(tip,mix(p.y,wet,smoothstep(.46,.94,reach))-.057);
		p.y=mix(settled,p.y,smoothstep(.03,.68,ground.y));
	}
	return p;
}

// Shoots grow away from the open mail route. A smooth limiting curve leaves
// the bole and the entire water-facing half of the crown unchanged.
instance uniform vec4 trail_plane : instance_index(1) = vec4(0.);
vec3 trim_shoot(vec3 p, vec3 base){
	if(trail_plane.w>.5){
		float extent=trail_plane.z;
		float depth=dot(p.xz-base.xz,trail_plane.xy);
		float edge=.51*extent;
		float extra=max(.0,depth-edge);
		p.xz-=trail_plane.xy*(extra*extra/(extra+extent-edge));
	}
	return p;
}
