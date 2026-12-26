shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grey : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D crag : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D vein : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lichen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pebbles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuff : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet_day=0.;
uniform float sunlight=1.;
varying vec3 rock;
varying vec3 world_n;
varying vec4 exposure;

void vertex(){
	rock=VERTEX;
	world_n=NORMAL;
	exposure=COLOR;
}

void fragment(){
	vec3 axis=normalize(world_n);
	vec3 w=pow(abs(axis),vec3(3.6));
	w/=max(.001,w.x+w.y+w.z);
	float sun=exposure.r;
	float cavity=exposure.g;
	float outside=exposure.a;
	float trail=(1.-exposure.b)*smoothstep(.56,.93,axis.y);
	float crown=smoothstep(.18,.86,axis.y);
	float layer=rock.y+.24*rock.x+.083*rock.z;
	float seam=.11*sin(layer*1.44+sin(rock.x*.87+rock.z*.533));
	vec2 face=vec2(rock.x,-layer-seam)*vec2(.123,.166);
	vec2 across=vec2(rock.z,-layer-seam)*vec2(.121,.174);
	vec2 lid=rock.xz*.185;
	vec3 coarse=texture(crag,face).rgb*w.z+texture(crag,across).rgb*w.x+texture(grey,lid).rgb*w.y;
	vec2 chip_uv=vec2(rock.x*.76-rock.z*.419,rock.y*.94+rock.z*.56)*.491;
	vec3 chips=texture(grey,chip_uv).rgb;
	vec3 flakes=texture(lichen,vec2(rock.x*.67+rock.z*.3,rock.z*.61-rock.y*.63)*.16).rgb;
	float luma=dot(coarse,vec3(.26,.61,.13));
	vec3 granite=mix(coarse,vec3(luma),.52)*(.49+chips*vec3(2.11,2.27,2.29));
	float green=smoothstep(.19,.73,flakes.g*1.7+.29*crown)*sun;
	granite*=mix(vec3(.94,.89,.83),vec3(.62,.752,.53),green);
	float quartz=smoothstep(.874,.964,cos(layer*4.57+.64*chips.y+flakes.g*4.14))*(1.-smoothstep(.013,.236,flakes.b));
	granite+=quartz*.139*vec3(.49,.46,.411);
	float seep=clamp(.176+.62*(1.-outside)+wet_day*.44,0.,1.);
	float water=seep*smoothstep(.17,.72,flakes.g*1.89+.24*chips.r+.16-.18*crown+.19*trail);
	vec2 floor_uv=rock.xz*.551;
	granite=mix(granite,texture(pebbles,floor_uv).rgb*vec3(.81,.825,.73),trail*.89);
	float dark=clamp((1.-.57*cavity)*(.52+.55*sun),.197,1.);
	ALBEDO=granite*(1.04-water*.41)*dark;
	ROUGHNESS=mix(.91,.22,water)-quartz*.073;
	SPECULAR=.2+water*.33;
	AO=clamp((1.-cavity)*.79+.81*sun,.106,1.);
	AO_LIGHT_AFFECT=.1;
	// Soft diffuse skylight under the blowhole, independent of direct noon sun.
	float spill=exp(-.102*dot(rock.xz-vec2(-1077.1,345.3),rock.xz-vec2(-1077.1,345.3)));
	EMISSION=granite*spill*sunlight*vec3(.32,.443,.46);
	if(distance(CAMERA_POSITION_WORLD,rock)<101.){
		vec2 k=texture(vein,face).rg*2.-1.;
		vec2 l=texture(vein,across).rg*2.-1.;
		vec2 m=texture(grit,lid).rg*2.-1.;
		vec2 n=texture(grit,chip_uv).rg*2.-1.;
		vec2 boot=texture(scuff,floor_uv).rg*2.-1.;
		vec3 relief=vec3(k.x,-k.y,0.)*w.z+vec3(0.,-l.y,l.x)*w.x+vec3(m.x,0.,m.y)*w.y;
		relief=mix(relief,vec3(boot.x,0.,boot.y),trail);
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(relief*.723+vec3(n.x,n.y,-n.x)*.27));
	}
}
