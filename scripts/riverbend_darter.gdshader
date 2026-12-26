shader_type spatial;
render_mode cull_disabled,world_vertex_coords,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2D basin:filter_linear,repeat_disable;
uniform vec4 grid;
uniform vec4 brush;
uniform float daylight=1.;
varying float wing;
varying float tint;
varying float sun;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	vec4 seed=INSTANCE_CUSTOM;
	wing=UV2.y;
	tint=seed.w;
	float t=TIME*(.79+seed.x*.44)+seed.y*93.;
	float burst=smoothstep(-.21,.81,sin(t*2.61+.51*cos(t*.72)));
	float distance_to=distance(base,CAMERA_POSITION_WORLD);
	float fade=(1.-smoothstep(6.3,11.7,distance_to))*daylight*(1.-smoothstep(.24,.77,climate.x));
	if(fade<.001)VERTEX=base;
	else{
		// Hang over a shoal, dart downstream and double back into the current.
		vec3 forward=normalize(MODEL_MATRIX[0].xyz);
		vec3 bank=normalize(MODEL_MATRIX[2].xyz);
		float a=1.13*sin(t*.94+.22*sin(t*1.14));
		float b=.29*sin(t*1.87-.74)+.081*cos(t*4.3);
		vec3 midway=base+forward*a+bank*b;
		float phase=13.1*t+seed.w*27.;
		midway.y+=.088+.078*sin(t*1.49)+.26*burst+.024*sin(phase*.46);
		vec2 d=midway.xz-brush.xz;
		float avoid=(1.-smoothstep(.22,1.21,length(d)))*(1.-smoothstep(1.3,2.7,abs(brush.y-base.y)));
		midway.xz+=normalize(d+vec2(.001))*avoid*.54;
		midway.y+=avoid*.77;
		vec4 shelf=textureLod(basin,(midway.xz-grid.xy+.5)/grid.zw,0.);
		midway.y=max(midway.y,max(shelf.r,shelf.b)+.112);
		float yaw=1.35*cos(t*.94+.22*sin(t*1.14))+sin(t*.77)*.74;
		vec3 move=cos(yaw)*bank+sin(yaw)*forward;
		move.y=.082*sin(t*2.82)+.069*burst;
		move=normalize(move);
		vec3 side=normalize(cross(move,vec3(.0,1.,.0)));
		vec3 vertical=cross(side,move);
		vec3 q=transpose(mat3(MODEL_MATRIX))*(VERTEX-base);
		vec3 n=transpose(mat3(MODEL_MATRIX))*NORMAL;
		if(wing>.5){
			float stroke=.213+.448*sin(phase*6.37-wing*1.074);
			float span=abs(q.x);
			q.x*=cos(stroke);
			q.y+=span*sin(stroke);
			q.z+=(q.z-UV2.x)*.174*cos(phase*6.37);
			n=normalize(vec3(-sign(q.x)*sin(stroke),cos(stroke),.079));
		}
		VERTEX=midway+(side*q.x+vertical*q.y-move*q.z)*(1.04+seed.z*.39)*fade;
		NORMAL=normalize(side*n.x+vertical*n.y-move*n.z);
	}
	sun=fade;
}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	NORMAL=n;
	vec3 body=mix(COLOR.rgb,COLOR.rgb*vec3(.91,1.37,.57),smoothstep(.44,.89,tint));
	ALBEDO=body;
	ROUGHNESS=.294;
	METALLIC=.31;
	ALPHA=1.;
	if(wing>.5){
		float cord=min(UV.y,1.-UV.y);
		float frame=1.-smoothstep(.021,.072+fwidth(cord),cord);
		float cell=UV.x*11.84+UV.y*.47;
		float vein=(1.-smoothstep(.02,.096+fwidth(cell),abs(fract(cell)-.5)))*(1.-smoothstep(.07,.57,fwidth(cell)));
		float mark=smoothstep(.71,.783,UV.x)*(1.-smoothstep(.82,.877,UV.x))*(1.-smoothstep(.17,.32,UV.y));
		float line=max(frame,vein*.62);
		ALBEDO=mix(mix(vec3(.34,.576,.614),vec3(.049,.12,.104),line),vec3(.48,.164,.041),mark);
		ALPHA=.29+.65*max(line,mark);
		ROUGHNESS=.18;
	}
	ALPHA*=sun;
}
