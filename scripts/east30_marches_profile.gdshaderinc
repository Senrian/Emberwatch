// Terrain morphing is evaluated against the same observer that picks
// the mesh. A flying camera and the shadow pass see the same hillside.
uniform vec2 terrain_eye=vec2(.0);
instance uniform vec3 terrain_level=vec3(.0);

vec3 profile_vertex(vec2 local,vec2 center,vec2 uv,float h){
	float pitch=terrain_level.x;
	if(pitch>.0){
		vec2 outside=max(vec2(.0),abs(terrain_eye-center)-128.);
		float patch_gap=length(outside);
		float border=128.-max(abs(local.x),abs(local.y));
		if(patch_gap>terrain_level.y&&border>.001){
			float t=smoothstep(terrain_level.y,terrain_level.z,patch_gap);
			vec2 gap=mod(local+128.,vec2(2.*pitch));
			if(pitch>=4.&&border<=2.*pitch){
				// Only the inner strip moves sideways. The four boundaries
				// stay on all 65 of their original four-metre samples.
				float span=128.-2.*pitch;
				vec2 next=clamp(local-gap,vec2(-span),vec2(span));
				vec2 delta=next-local;
				if(dot(delta,delta)>.001){
					h=mix(h,survey(uv+delta/DOMAIN),t);
					local+=delta*t;
				}
			}else if((pitch>=4.&&gap.x+gap.y>.001)||gap.x*gap.y>.001){
				// A removed sample lies halfway along the parent triangle's
				// edge. The grid and PlaneMesh both use the same diagonal.
				vec2 axis=vec2(gap.x,-gap.y)/DOMAIN;
				h=mix(h,.5*(survey(uv-axis)+survey(uv+axis)),t);
			}
		}
	}
	return vec3(local.x,h,local.y);
}
