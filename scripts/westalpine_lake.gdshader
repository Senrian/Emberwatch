shader_type spatial;
render_mode cull_disabled,depth_draw_always,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/riverbend_glass.gdshaderinc"
uniform sampler2D elevation: filter_linear,repeat_disable;
uniform sampler2D swell: filter_linear_mipmap,repeat_enable;
uniform bool economy=false;
uniform vec4 cloud=vec4(.23,.32,.48,.0);
uniform vec4 wakes[6];
varying vec3 p;
varying vec2 slope;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float a=dot(p.xz,vec2(.43,.27))-TIME*1.54;
	float b=dot(p.xz,vec2(-.177,.68))-TIME*1.91;
	float strength=.67+cloud.w*1.17;
	float rise=(sin(a)*.037+sin(b)*.014)*strength;
	VERTEX.y+=rise;
	p.y+=rise;
	slope=-(vec2(.01591,.00999)*cos(a)+vec2(-.002478,.00952)*cos(b))*strength;
}
void fragment(){
	vec3 view=normalize(CAMERA_POSITION_WORLD-p);
	float d=distance(CAMERA_POSITION_WORLD,p);
	float wave=cloud.w;
	float z=textureLod(scene_depth,SCREEN_UV,0.).r;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float segment=max(.0,VERTEX.z-back.z/max(.000001,back.w));
	float bed=textureLod(elevation,(p.xz+4098.)/8196.,0.).r;
	float below=max(.0,p.y-bed);
	vec4 a=texture(swell,p.xz*.029+vec2(-.031,.019)*TIME);
	vec4 b=texture(swell,p.zx*vec2(.192,.326)+vec2(.116,.054)*TIME+.084*a.gb);
	float ripple=1.-smoothstep(32.,441.,d);
	vec2 n=slope+(a.rg-.5)*.083+(b.rg-.5)*.052*ripple;
	n*=.74+wave*1.62;
	float foam=.0;
	if(d<39.){
		vec4 c=texture(swell,p.xz*vec2(.72,1.122)+TIME*vec2(.14,-.32));
		n+=(c.gb-.5)*(.031+wave*.119)*(1.-smoothstep(24.,39.,d));
		for(int j=0;j<6;j++){
			vec4 ring=wakes[j];
			if(ring.z<.0)continue;
			vec2 xz=p.xz-ring.xy;
			if(dot(xz,xz)>5.76)continue;
			float gap=length(xz);
			float front=gap-.084-ring.z*1.53;
			float strength=exp(-front*front*47.)*ring.w*(1.-smoothstep(.14,1.17,ring.z));
			n+=xz/(gap+.001)*cos(front*34.)*strength*.273;
			foam=max(foam,strength*c.a);
		}
	}
	vec3 axis=normalize(vec3(n.x,1.,n.y));
	float facing=clamp(dot(view,axis),.0,1.);
	float glass=.03+.97*pow(1.-facing,4.2);
	float depth=1.-exp(-.44*below);
	vec3 blue=mix(vec3(.072,.224,.166),vec3(.009,.069,.098),depth);
	blue*=mix(.76,1.11,a.b+.19*b.a);
	blue=mix(blue,vec3(.052,.096,.113),wave*.63);
	vec3 sky=cloud.rgb*(.461-.223*wave);
	vec3 bank=sky;
	float hit=.0;
	if(!economy && d<542. && facing<.783 && view.y>.0){
		vec3 normal=normalize(mix(vec3(.0,1.,.0),axis,.38));
		vec3 ray=reflect(-view,normal);
		ray.y=max(.008,ray.y);
		vec4 echo=bank_reflection(mat3(VIEW_MATRIX)*ray,PROJECTION_MATRIX,SCREEN_UV,FRAGCOORD.z);
		hit=echo.a*(1.-smoothstep(343.,542.,d))*(1.-smoothstep(.47,.78,facing));
		bank=mix(bank,echo.rgb,hit);
	}
	float mirror=.096+.743*glass;
	ALBEDO=mix(blue,vec3(.43,.62,.64),foam*.83)*(1.-mirror);
	EMISSION=bank*mirror;
	NORMAL=mat3(VIEW_MATRIX)*axis;
	ROUGHNESS=.138+.083*wave+.09*foam;
	SPECULAR=.473*(1.-hit*.83);
	ALPHA=smoothstep(.0,.21,segment)*clamp(.223+.724*depth+.633*glass+.21*foam,.14,.988);
}
