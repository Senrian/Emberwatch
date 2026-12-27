shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D bark:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D scars:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D folio:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D elevation:filter_linear,repeat_disable;
uniform int habit=0;
instance uniform float detail_load=1.;
varying vec3 tint;
varying vec3 n;
varying float exposure;
varying flat float edge;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 local=VERTEX-root;
	float distance_to_eye=distance(CAMERA_POSITION_WORLD,root);
	edge=detail_load*smoothstep(-7.,7.,handover(root)-distance_to_eye);
	n=NORMAL;
	tint=COLOR.rgb;
	float seed=INSTANCE_CUSTOM.r;
	exposure=.717+.199*smoothstep(.0,1.8,local.y)+.126*smoothstep(1.2,7.,local.y);
	if(edge<.001){
		VERTEX=root;
	}else{
		vec2 movement=wood_motion(VERTEX,root,TIME);
		if(COLOR.a<.3 && local.y<2.2) {
			vec2 uv=(VERTEX.xz-vec2(-4098.,4094.))/vec2(4100.,3076.);
			vec2 baseline=(root.xz-vec2(-4098.,4094.))/vec2(4100.,3076.);
			float delta=textureLod(elevation,uv,.0).r-textureLod(elevation,baseline,.0).r;
			VERTEX.y+=clamp(delta,-.84,.84)*(1.-smoothstep(.0,2.2,local.y));
			movement*=smoothstep(.0,1.37,local.y);
		}
		if(COLOR.a>.392 && COLOR.a<.71){
			float turn=sin(2.87*VERTEX.x+.71*VERTEX.y+2.26*VERTEX.z-3.093*TIME);
			float gust_value=gust(VERTEX.xz,TIME);
			float flex=turn*(.021+.037*gust_value);
			if(COLOR.a>.61)flex*=1.-UV.y;
			VERTEX.xyz+=flex*vec3(.294,.567,.59);
			tint*=mix(vec3(.81,.916,.991),vec3(1.197,1.101,.97),seed);
			n=normalize(n+vec3(.11*turn,.359,.174*turn));
		}
		VERTEX.xz+=movement;
	}
}
void fragment(){
	if(edge<.999 && threshold(FRAGCOORD.xy)>edge)discard;
	vec3 ink=tint;
	vec3 norm=normalize(n);
	float wet=climate.y;
	float rough=.81;
	float opacity=1.;
	float kind=COLOR.a;
	if(kind<.148){
		vec2 uv=UV*vec2(1.491,.719);
		vec2 scar=texture(scars,uv).xy-.5;
		vec3 fibre=texture(bark,uv).rgb;
		ink=mix(tint*.79,fibre,.453);
		if(habit==1 && kind>.062){
			// The fresh harvest leaves a jagged red sleeve at ground level.
			float lip=2.04+.164*sin(18.85*UV.x)+.081*sin(56.55*UV.x)+.17*scar.y;
			vec3 stripped=tint*(.796+fibre*1.43+scar.x*.511);
			ink=mix(stripped,ink*.582,smoothstep(lip-.071,lip,UV.y));
		}else if(habit==4){
			vec2 diamond=vec2(UV.x*17.,UV.y*3.801)+scar*.241;
			float cell=abs(cos(diamond.x*PI))+.937*abs(cos(diamond.y*PI));
			float ledge=smoothstep(.48,.851,cell);
			ink=ink*(.527+.712*ledge)+vec3(.061,.034,.013)*ledge;
			scar.y+=.246*sin(cell*4.);
		}else if(habit==2){
			float furrow=cos(25.13*UV.x+.891*UV.y+.477*sin(3.69*UV.y)+.773*scar.x);
			ink*=.883+.259*furrow;
			ink=mix(ink,vec3(dot(ink,vec3(.212,.712,.076))),.21);
		}
		vec3 side=normalize(cross(norm,vec3(.113,.968,.026)));
		norm=normalize(norm+.937*(side*scar.x+cross(side,norm)*scar.y));
	}else if(kind>.613 && kind<.718){
		vec4 spray=texture(folio,UV,-.24);
		ink*=spray.rgb*vec3(2.7,1.98,2.4);
		opacity=spray.a;
		BACKLIGHT=ink*.41;
		rough=.756;
	}else if(kind>.371 && kind<.591){
		float vein=1.-smoothstep(.002,.063,abs(UV.x-.5));
		ink*=.931+.211*vein+.114*cos(196.33*UV.x);
		BACKLIGHT=ink*.31;
		rough=.711;
	}else if(kind>.718){
		rough=.53;
	}
	vec3 local=normalize(mat3(VIEW_MATRIX)*norm);
	NORMAL=dot(local,VIEW)<.0?-local:local;
	ALPHA=opacity;
	ALPHA_SCISSOR_THRESHOLD=.327;
	ALBEDO=ink*exposure*(1.-wet*.243);
	ROUGHNESS=rough-.27*wet;
	SPECULAR=.189+.1*wet;
}
