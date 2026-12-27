shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tar:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec2 datum;
uniform vec2 axis;
uniform float wet=.0;
uniform float half_width=6.;
uniform float span=64.;
varying vec3 point;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float line(float offset,float width,float aa){
	return 1.-smoothstep(width-aa,width+aa,abs(offset));
}
void fragment(){
	vec2 q=point.xz-datum;
	float x=abs(dot(q,vec2(axis.y,-axis.x)));
	float z=dot(q,axis);
	float aa=clamp(.43*fwidth(x),.01,.294);
	float faded=1.-smoothstep(119.,300.,distance(point,CAMERA_POSITION_WORLD));
	vec2 uv=point.xz*.191;
	vec3 grain=texture(tar,uv).rgb;
	vec3 road=mix(grain,vec3(dot(grain,vec3(.273,.587,.14))),.731)*vec3(.586,.623,.686);
	float wheel=abs(abs(x-2.)-.783);
	road*=.84+.16*smoothstep(.014,.43,wheel);
	road*=.63+.37*smoothstep(.0,1.29,half_width-x);
	float shoulder=line(x-4.09,.081,aa);
	float dash=line(x,.074,aa)*smoothstep(.0,.191,cos(z*.5235988));
	float visible=clamp(.61+.71*grain.r,.5,.89)*faded;
	road=mix(road,vec3(.823,.794,.672),visible*max(shoulder,dash));
	float section=mod(z+span*.5,span)-span*.5;
	float joint=line(section,.093,aa)*faded;
	float gasket=line(abs(section)-.086,.019,aa)*faded;
	road=mix(road,vec3(.034,.036,.037),joint);
	road=mix(road,vec3(.173,.168,.163),gasket);
	float film=wet*smoothstep(.04,.19,grain.g);
	ALBEDO=road*(1.-wet*.261-.127*film);
	ROUGHNESS=.801-.241*wet-.377*film-.22*joint;
	SPECULAR=.226+.169*wet;
	NORMAL_MAP=texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH=faded*(.622-.414*film);
}
