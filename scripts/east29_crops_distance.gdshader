shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled;
#include "res://scripts/understory_wind.gdshaderinc"
uniform sampler2DArray stand:source_color,filter_linear_mipmap,repeat_disable;
uniform float spans[16];
// One 256 m stand covers sixteen 64 m detail cells. On a fast approach
// the old crown stays visible until its matching detailed stem is ready.
instance uniform vec4 cell_load_0=vec4(.0);
instance uniform vec4 cell_load_1=vec4(.0);
instance uniform vec4 cell_load_2=vec4(.0);
instance uniform vec4 cell_load_3=vec4(.0);
varying flat float layer;
varying flat float edge;
varying flat float overhead;
varying flat vec3 pigment;
varying vec3 n;
varying flat float moss;
varying flat vec2 age;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	bool streamed=INSTANCE_CUSTOM.w>.998;
	if(streamed)root.y-=.127+.18*max(.0,length(MODEL_MATRIX[0].xyz)-length(MODEL_MATRIX[1].xyz));
	vec3 delta=CAMERA_POSITION_WORLD-root;
	float dist=max(length(delta),.01);
	int kind=int(INSTANCE_CUSTOM.r+.04);
	bool imported=kind>=16;
	if(imported)kind-=16;
	float seed=INSTANCE_CUSTOM.g;
	float near_value=smoothstep(-7.,7.,handover(root)-dist);
	if(streamed&&near_value>.0){
		ivec2 local=ivec2(mod(floor(root.xz*.015625),4.));
		vec4 row=local.y==0?cell_load_0:(local.y==1?cell_load_1:(local.y==2?cell_load_2:cell_load_3));
		near_value*=row[local.x];
	}
	float reach=clamp(INSTANCE_CUSTOM.a,.12,1.)*mix(.709,1.,smoothstep(64.,89.,tree_range));
	float far_value=1.-smoothstep((1691.+seed*184.)*reach,(2036.+seed*167.)*reach,dist);
	edge=1.-(1.-near_value)*far_value;
	if(kind>=11||edge>.999){
		VERTEX=root;
	}else{
		bool western=!imported && root.x<.0 && root.z>=4096. && kind<5 && spans[11]>.01;
		int entry=western?11+kind:kind;
		float size=length(MODEL_MATRIX[0].xyz)*spans[entry];
		float high=length(MODEL_MATRIX[1].xyz)*spans[entry];
		vec3 center=root+vec3(.0,high*.477,.0);
		vec3 eye=normalize(CAMERA_POSITION_WORLD-center);
		vec3 across=normalize(vec3(eye.z+.000001,.0,-eye.x));
		vec3 up=cross(eye,across);
		float pitch=clamp(eye.y,.0,1.);
		// Resolve adjacent elevations with a single stochastic atlas tap.
		float view_kind=smoothstep(.271+.096*seed,.411+.096*seed,pitch)+
			smoothstep(.843+.052*seed,.941+.053*seed,pitch);
		layer=float(entry)*3.+view_kind;
		overhead=smoothstep(.21,.87,pitch);
		float roll=INSTANCE_CUSTOM.b*TAU;
		float side=dot(across,vec3(cos(roll),.0,-sin(roll)));
		float mirror=seed<.5?-1.:1.;
		float u=UV.x-.5;
		float v=.5-UV.y;
		if(kind==8||kind==9){
			float lean=kind==8?.127:.164;
			u+=lean*(side-mirror)*(1.-UV.y);
		}
		// Keep the root attached on oblique slopes even for views below it.
		up=normalize(mix(vec3(.0,1.,.0),up,smoothstep(.07,.56,pitch)));
		float sway=.037*gust(root.xz,TIME)*(1.-UV.y);
		moss=float(kind<4);
		age=vec2(roll,seed);
		VERTEX=center+size*across*u+mix(high,size,overhead)*up*v+vec3(sway,.0,sway*.37);
		n=normalize(vec3(.0,.874,.0)+across*u*2.486+eye*.399+up*v*1.381);
		if(mirror<.0)UV.x=1.-UV.x;
		pigment=mix(vec3(.797,.876,.997),vec3(1.217,1.181,1.037),seed);
		pigment*=.92+.146*seed_at(root.xz);
		if(western)pigment*=vec3(1.084,1.098,.996);
		else if(kind==4)pigment*=vec3(.251,.399,.226);
		else if(kind==5)pigment*=vec3(.67,.731,.49);
		else if(kind==6)pigment*=vec3(.51,.643,.327);
		else if(kind==7)pigment*=vec3(.388,.434,.211);
		else if(kind>7)pigment*=vec3(.674,.721,.451);
		else{
			float broad=step(.5,float(kind))*step(float(kind),2.5);
			vec3 green=mix(vec3(1.047,1.079,.978),vec3(1.331,1.206,1.097),broad);
			float stunted=1.-smoothstep(.36,.84,high/size);
			pigment*=green*(1.+.21*stunted);
		}
	}
}
void fragment(){
	if(edge>.001&&threshold(FRAGCOORD.xy)<edge)discard;
	vec2 leaf_uv=UV;
	// Stagger the profile of each distant crown while keeping the trunk
	// on its actual root. The offset vanishes in a plan view.
	if(moss>.5){
		float top=(1.-smoothstep(.31,.94,UV.y))*(1.-overhead);
		vec2 r=vec2(sin(UV.y*16.+age.x),sin(UV.x*19.+age.x*2.));
		leaf_uv+=r*top*(.011+.017*age.y);
	}
	float sheet=floor(layer);
	if(fract(layer)>.0&&threshold(FRAGCOORD.yx+age.y*41.)<fract(layer))sheet+=1.;
	vec4 color=texture(stand,vec3(leaf_uv,sheet),-.56);
	ALPHA=color.a;
	ALPHA_SCISSOR_THRESHOLD=.249;
	vec3 normal=normalize(mat3(VIEW_MATRIX)*n);
	NORMAL=normal;
	float shade=mix(.567+.611*smoothstep(.117,.797,1.-UV.y),.968,overhead);
	ALBEDO=color.rgb*pigment*shade*(1.-climate.y*.19);
	BACKLIGHT=color.rgb*.117;
	ROUGHNESS=.927;
}
