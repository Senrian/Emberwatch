shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grey:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stratum:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grit:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D vein:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D basin:filter_linear,repeat_disable;
uniform vec4 grid;
varying vec3 p;
varying vec3 un;

void vertex(){
	p=VERTEX;
	un=NORMAL;
}

void fragment(){
	vec3 axis=normalize(un);
	vec3 paint=pow(abs(axis),vec3(4.6));
	paint/=max(.0001,paint.x+paint.y+paint.z);
	float bed=p.y+.139*p.x-.057*p.z+.11*sin(p.x*1.01+p.z*.37);
	vec2 uv=vec2(p.x,-bed)*vec2(.079,.123);
	vec2 side=vec2(p.z,-bed)*vec2(.091,.119);
	vec2 roof=p.xz*.17;
	vec3 coarse=texture(stratum,uv).rgb*paint.z+texture(stratum,side).rgb*paint.x+texture(grey,roof).rgb*paint.y;
	vec2 streaks=vec2(p.x*.85-p.z*.42,p.y+p.z*.33)*.293;
	vec3 chips=texture(grey,streaks).rgb;
	float shade=texture(moss,vec2(p.x*.63+p.z*.12,p.z*.44-p.y*.16)*.128).g;
	vec3 granite=mix(coarse,vec3(dot(coarse,vec3(.299,.587,.114))),.47);
	granite*=vec3(.83,.843,.84)*(.51+chips*vec3(1.96,2.21,2.34));
	float lichen=smoothstep(.29,.88,shade*1.94+.48*axis.y);
	granite*=mix(vec3(.92,.95,1.),vec3(.71,.815,.58),lichen);
	vec4 river=texture(basin,(p.xz-grid.xy+.5)/grid.zw);
	float h=river.b;
	vec2 a=p.xz-vec2(-1456.,156.);
	vec2 b=p.xz-vec2(-1115.,387.);
	float spray=1.-smoothstep(8.,19.,min(length(a),length(b)));
	float soaked=max(spray*.72,(1.-smoothstep(.14,1.71,p.y-h))*(1.-smoothstep(1.,4.4,river.g)));
	ALBEDO=granite*(1.-.36*soaked)*(.93+.08*sin(bed*1.78));
	ROUGHNESS=.86-.39*soaked;
	SPECULAR=.183+.145*soaked;
	if(distance(CAMERA_POSITION_WORLD,p)<141.){
		vec2 k=texture(vein,uv).rg*2.-1.;
		vec2 l=texture(vein,side).rg*2.-1.;
		vec2 m=texture(grit,roof).rg*2.-1.;
		vec2 n=texture(grit,streaks).rg*2.-1.;
		vec3 relief=vec3(k.x,-k.y,0.)*paint.z+vec3(0.,-l.y,l.x)*paint.x+vec3(m.x,0.,m.y)*paint.y;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(relief*.67+vec3(n.x,n.y,-n.x)*.21));
	}
}
