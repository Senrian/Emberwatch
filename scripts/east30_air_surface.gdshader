shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oxide : source_color, filter_linear_mipmap, repeat_enable;
uniform float night=0.;
uniform float wet=0.;
uniform float phase=0.;
varying vec3 q;
varying vec3 weights;
varying flat int kind;
void vertex(){
	q=VERTEX;
	kind=int(UV.x+.5);
	vec3 normal=abs(NORMAL);
	weights=normal*normal*normal*normal;
	weights/=max(.0001,dot(weights,vec3(1.)));
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec2 plane=q.xz*weights.y+q.xy*weights.z+q.zy*weights.x;
	vec3 color=pow(max(COLOR.rgb,vec3(.002)),vec3(2.2));
	float rough=.63;
	float metal=.0;
	if(kind==90 || kind==91){
		vec2 uv=q.xz*.162;
		vec3 paving=texture(asphalt,uv).rgb;
		vec3 distress=texture(asphalt,uv*.377+.88).rgb;
		if(kind==90){
			color=mix(paving,distress,.281)*color*1.9;
			// Remnants of rubber along the two wheel tracks.
			float track=abs(abs(q.x)-1.141);
			float braking=(1.-smoothstep(.027,.293,track))*(1.-smoothstep(0.,93.,abs(q.z-48.)));
			color*=1.-.49*braking;
		}else{
			float grain=texture(oxide,uv*3.).r;
			color*=clamp(.866+grain*1.72-.27*paving.r,.361,1.11);
		}
		vec3 bump=texture(relief,uv).rgb*2.-1.;
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(bump.x,0.,bump.y,0.)).xyz*.352);
		rough=.81-.48*wet;
	}else if(kind==92 || kind==8){
		EMISSION=color*((kind==92?1.76:.41)+night*1.61);
		rough=.23;
	}else if(kind==9){
		float edge=pow(1.-max(.0,dot(NORMAL,VIEW)),3.3);
		color*=vec3(.29,.41,.51)+.41*edge;
		EMISSION=vec3(.197,.108,.041)*night*mix(.38,1.36,step(.52,fract(plane.x*.381+.142)));
		metal=.29;
		rough=.135;
	}else if(kind==93 || kind==1){
		vec3 grain=texture(wood,plane*vec2(.62,2.67)).rgb;
		color*=clamp(grain*3.81+.39,vec3(.26),vec3(1.6));
		rough=.81-wet*.239;
	}else if(kind==6 || kind==94){
		vec3 grain=texture(stone,plane*.292).rgb;
		color*=clamp(grain*2.1+.41,vec3(.31),vec3(1.39));
		if(kind==94)color*=1.-.145*step(.987,fract(plane.x*.596));
		rough=.772-.335*wet;
	}else if(kind==2 || kind==23 || kind==73){
		vec3 grit=texture(oxide,plane*.216).rgb;
		color*=.854+.447*grit;
		metal=kind==73?.291:.554;
		rough=(kind==23?.56:.342)-wet*.109;
	}else if(kind==72){
		rough=.851;
	}else if(kind==95){
		EMISSION=color*(.142+.891*night);
	}
	if(kind!=92 && kind!=8)color*=1.-.161*wet*weights.y;
	ALBEDO=color;
	METALLIC=metal;
	ROUGHNESS=rough;
}
