shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D negative : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float bath=1.0;
uniform float gloss=.0;
uniform float curl=.0;
uniform float lit=.174;
uniform float register_shift=.0;
uniform float target_aspect=1.68;
uniform float tint=.0;

float grain(vec2 v){return fract(52.982*fract(dot(v,vec2(.06711,.005837))));}
void vertex(){
	float edge=pow(abs(UV.x-.5)*2.,2.);
	VERTEX.z+=curl*(.007*edge+.011*UV.y*UV.y+.004*sin(5.27*UV.x)*UV.y);
}
void fragment(){
	vec2 st=(UV-vec2(.5,.472))/vec2(.939,.844);
	vec2 sz=vec2(textureSize(negative,0));
	float ratio=sz.x/max(1.,sz.y);
	st*=vec2(max(1.,target_aspect/ratio),max(1.,ratio/target_aspect));
	float exterior=max(abs(st.x),abs(st.y));
	float edge=1.-smoothstep(.498,.501,exterior);
	vec3 image=texture(negative,st+.5).rgb;
	float muted=dot(image,vec3(.3,.606,.094));
	vec3 vintage=muted*vec3(1.13,1.,.86);
	image=mix(image,vintage,tint);
	float fleck=grain(floor(UV*vec2(1143.,687.)));
	float chemical=.09*sin((UV.x*6.31+UV.y*2.5)+register_shift)+.043*cos(7.*UV.x+16.*UV.y);
	float latent=smoothstep(-.036,.894,(bath-.095)*1.3+chemical+.014*fleck);
	vec3 paper=vec3(.836,.799,.716)*(.993+.023*fleck);
	vec3 ink=pow(max(image,vec3(0.)),vec3(.872))*1.12;
	vec3 print_color=mix(paper,ink,edge*latent);
	ALBEDO=print_color*.598;
	EMISSION=print_color*(lit+.014*edge);
	ROUGHNESS=mix(.697,.201,gloss);
	SPECULAR=.23+.34*gloss;
}
