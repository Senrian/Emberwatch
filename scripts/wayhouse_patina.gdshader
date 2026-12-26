shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D weathering : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 lacquer : source_color;
uniform float alloy;
uniform float rough;
varying vec2 sample_uv;

void vertex() {
	vec3 extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 q=VERTEX*extent;
	vec3 a=abs(NORMAL);
	sample_uv=(a.y>.6?q.xz:(a.z>.6?q.xy:q.yz))*1.14+vec2(.523,.196);
}
void fragment() {
	vec3 stains=texture(weathering,sample_uv).rgb;
	float grime=clamp((stains.r-stains.b)*1.43,0.,1.);
	float worn=smoothstep(.29,.89,grime);
	vec2 q=min(UV,1.-UV);
	float edge=1.-smoothstep(.0,.036,min(q.x,q.y));
	vec3 paint=lacquer*(.71+.427*stains.g+.123*stains.r);
	vec3 bare=vec3(.182,.157,.123);
	vec3 rust=vec3(.154,.058,.018);
	ALBEDO=mix(mix(paint,rust,.314*worn),bare,smoothstep(.37,.92,edge)*(.273+.698*worn));
	METALLIC=mix(alloy,.78,edge*.69)*(1.-.46*worn);
	ROUGHNESS=clamp(rough+.24*worn-.057*edge,.19,.89);
}
