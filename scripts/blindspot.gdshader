shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D rear : source_color, filter_linear, repeat_disable;
uniform float side;
uniform bool live = false;
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float radius = length(d);
	if (radius > 1.0) discard;
	// Both mirrors share the rear lens. Their fields overlap at the centre.
	vec2 bent = d * (0.78 + 0.22 * radius * radius);
	vec2 uv = vec2(0.5 - 0.204 * side - bent.x * 0.282, 0.49 + bent.y * 0.446);
	vec3 view = live ? texture(rear, uv).rgb : mix(vec3(0.184,0.265,0.328),vec3(0.044,0.048,0.042),smoothstep(0.24,0.71,UV.y));
	ALBEDO = view * vec3(0.83,0.94,0.97) * (1.02 - 0.41 * pow(radius, 6.0));
	ALBEDO += vec3(0.012,0.022,0.032) * (0.26 + max(0.,1.0-UV.y));
	ALBEDO += vec3(0.15) * smoothstep(0.92,0.965,radius);
	ALBEDO *= 1.0 - smoothstep(0.967,1.0,radius);
}
