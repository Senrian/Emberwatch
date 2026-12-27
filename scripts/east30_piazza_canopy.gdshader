shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, diffuse_burley, specular_schlick_ggx;

// The canopy is sewn from radial panels. The ribs and sockets stay rigid,
// only the hem responds to short gusts.
uniform float billow : hint_range(0.,1.) = .87;
varying vec3 canvas;
varying vec3 point;
void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	float phase=origin.x*.316+origin.z*.237;
	float edge=smoothstep(.821,1.16,UV.y);
	float gust=.5+.5*sin(TIME*.646+phase);
	float flutter=sin(2.221*TIME+VERTEX.x*2.431+VERTEX.z*1.557+phase);
	float response=billow*edge*gust*(.731+.269*sin(UV.x*3.14159));
	VERTEX.x+=.021*response*flutter;
	VERTEX.z+=.011*response*flutter;
	VERTEX.y+=.018*response*abs(flutter);
	canvas=pow(max(COLOR.rgb,vec3(.001)),vec3(2.036));
	point=VERTEX;
}

void fragment(){
	vec2 p=vec2(UV.x*.732,UV.y*1.537);
	vec2 warp=sin(p*vec2(1142.,837.));
	float derivative=clamp(length(fwidth(p)),.0001,.231);
	float weave=warp.x*warp.y*(1.-smoothstep(.002,.011,derivative));
	float seam=1.-smoothstep(.004,.021+derivative,min(UV.x,1.-UV.x));
	float wire=1.-smoothstep(.005,.019+derivative,abs(UV.y-1.));
	float stitch=step(.47,fract(UV.y*187.))*(1.-smoothstep(.002,.012,derivative));
	float shadow=sin(point.x*15.73+point.z*22.341)*sin(point.x*13.19-point.y*33.64);
	float grain=.917+.093*weave+.041*shadow+.043*cos(UV.x*19.61);
	vec3 fabric=canvas*grain*(1.-.317*seam-.243*wire);
	fabric=mix(fabric,vec3(.677,.54,.328),seam*stitch*.476);
	float facing=abs(dot(NORMAL,VIEW));
	float velvet=(1.-facing)*(1.-facing);
	ALBEDO=fabric;
	ROUGHNESS=.891;
	EMISSION=fabric*(FRONT_FACING?.033:.139);
	ALPHA=clamp(.833+.043*weave+.093*seam+.074*wire+.069*velvet,.741,.972);
	NORMAL_MAP=vec3(.5+.071*weave,.5-.054*weave,1.);
}
