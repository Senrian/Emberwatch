// Player and animal pressure at six samples per metre. Skip the lookup
// for upright roots and all plants beyond the immediate neighbourhood.
uniform sampler2D passage_field: filter_linear, repeat_disable;
uniform vec3 passage_grid=vec3(.0);
vec3 settle_stem(vec3 point,vec3 foot) {
	float top=point.y-foot.y;
	if(top<.004 || passage_grid.z<=.0)return point;
	vec2 local=(point.xz-passage_grid.xy)*passage_grid.z;
	if(any(lessThan(local,vec2(.0))) || any(greaterThan(local,vec2(1.))))return point;
	float edge=max(abs(local.x-.5),abs(local.y-.5));
	float pressure=textureLod(passage_field,local,.0).r*(1.-smoothstep(.425,.5,edge));
	point.xz+=vec2(.27,.16)*min(.68,top)*pressure;
	point.y-=top*pressure*.93;
	return point;
}
