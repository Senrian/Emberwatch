shader_type spatial;
render_mode cull_disabled;
varying vec3 paint;
varying vec2 fiber;

void vertex() {
	vec3 anchor=MODEL_MATRIX[3].xyz;
	float phase=anchor.x*1.24+anchor.z*.73;
	float flap=TIME*1.91+phase;
	float s=UV.x*18.1+UV.x*UV.x*4.+sin(flap)*UV.y;
	float twist=TIME*2.8+UV.x*2.3+phase;
	float wind=sin(twist)+.39*sin(2.13*twist);
	VERTEX.z+=.013*sin(s)+UV.y*UV.y*(.062*wind+.063);
	VERTEX.y+=.012*cos(s)*UV.y+.013*wind*wind*UV.y;
	VERTEX.x+=.023*wind*UV.y;
	NORMAL=normalize(NORMAL+vec3(-.38*cos(s),.214*wind*UV.y,0.));
	paint=COLOR.rgb;
	fiber=UV;
}

void fragment() {
	float seam=step(.954,fiber.y)*step(fiber.y,.966);
	float stripe=smoothstep(.034,.023,abs(length((fiber-vec2(.5,.43))*vec2(.7,1.))-.156));
	float lines=step(abs(fiber.x-.5),.107)*step(abs(fiber.y-.428),.101)*step(sin(fiber.y*92.),-.77);
	float wear=.84+.07*sin(fiber.x*676.)+.055*cos(fiber.y*631.);
	ALBEDO=mix(paint,vec3(.84,.71,.52),clamp(seam+stripe+lines,0.,1.)*.92)*wear;
	ROUGHNESS=.89;
	BACKLIGHT=paint*.29;
}
