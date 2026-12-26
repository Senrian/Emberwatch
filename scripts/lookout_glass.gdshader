shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, specular_schlick_ggx;

// The glass is thin and lightly stained. Melt water follows the individual
// panes even while the wide west transom is swinging about its hinge.
uniform float wet=0.0;
varying vec2 sheet;
varying vec2 pane_ratio;
float hash(vec2 p) {
	return fract(52.982 * fract(dot(p,vec2(.07105,.00323))));
}
void vertex(){
	pane_ratio=vec2(max(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz)),length(MODEL_MATRIX[1].xyz));
	float across=length(MODEL_MATRIX[0].xyz)>length(MODEL_MATRIX[2].xyz)?VERTEX.x:VERTEX.z;
	sheet=vec2(across,VERTEX.y)*pane_ratio;
}
void fragment(){
	vec2 f=pane_ratio*.5-abs(sheet);
	float rim=1.-smoothstep(.007,.038,min(f.x,f.y));
	float drops=0.;
	if(wet>.002){
		vec2 uv=sheet*vec2(47.,12.)+7.0;
		float row=floor(uv.x);
		float seed=hash(vec2(4.34,row));
		uv.x+=(seed-.5)*.434+.043*sin(uv.y*3.8+seed*3.);
		uv.y-=TIME*mix(.18,1.22,seed)+8.3*seed;
		vec2 d=fract(uv)-.5;
		float drop=hash(floor(uv));
		drops=(1.-smoothstep(.08,.228,length(d*vec2(1.25,1.9))))*smoothstep(.23,.82,drop)*wet;
	}
	float grazing=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float scratch=hash(floor(sheet*676.));
	vec3 body=mix(vec3(.115,.185,.18),vec3(.49,.57,.61),rim);
	ALBEDO=body+vec3(.23,.296,.34)*drops;
	ROUGHNESS=.191+.176*rim+.049*scratch;
	METALLIC=.213;
	SPECULAR=.12;
	ALPHA=clamp(.027+rim*.128+grazing*grazing*.203+drops*.34+.006*scratch,.02,.73);
}
