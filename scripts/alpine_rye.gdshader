shader_type spatial;
render_mode cull_disabled;

// A gust moves across the field, with each curved ear bending a little later
// than its stem. UV2.x is stem height and UV2.y separates chaff from straw.
varying float shimmer;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float h=max(0.,UV2.x);
	float wave=sin(dot(p.xz,vec2(.44,.394))-1.738*TIME)+.52*sin(dot(p.xz,vec2(.917,-.81))-1.219*TIME);
	float leaf=sin(dot(p.xz,vec2(4.12,5.214))-3.21*TIME);
	float gust=wave*.097+.032*leaf;
	vec3 offset=vec3(gust,-abs(gust)*.35,gust*.431+.032*leaf)*h*h;
	vec2 brush=p.xz-CAMERA_POSITION_WORLD.xz;
	float step_in=1.-smoothstep(.08,.75,length(brush));
	step_in*=1.-smoothstep(1.72,2.68,abs(CAMERA_POSITION_WORLD.y-p.y));
	offset.xz+=brush*(1./max(.04,length(brush)))*step_in*h*.414;
	offset.y-=step_in*h*h*.348;
	VERTEX+=transpose(mat3(MODEL_MATRIX))*offset;
	shimmer=.083*wave+.047*leaf;
}
void fragment(){
	vec3 tint=COLOR.rgb;
	float vein=1.-smoothstep(.0,.261,abs(UV.x-.5));
	float kernel=.47+.53*sin(UV.y*49.+1.6*abs(UV.x-.5));
	float shade=.483+.366*smoothstep(.05,1.118,UV2.x);
	tint*=shade*(.791+shimmer+.103*vein+UV2.y*(.321*kernel-.117));
	tint=mix(tint,tint*vec3(.616,.881,.663),1.-smoothstep(.28,.91,UV2.x));
	NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(.0,1.,.0,.0)).xyz,.625));
	ALBEDO=tint;
	BACKLIGHT=tint*(.31+UV2.y*.131);
	ROUGHNESS=.849;
	SPECULAR=.191;
}
