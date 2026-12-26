shader_type spatial;
render_mode cull_disabled;
uniform vec3 warp : source_color = vec3(.53,.158,.101);
uniform vec3 stripe : source_color = vec3(.18,.076,.084);
uniform vec3 piping : source_color = vec3(.898,.688,.407);
uniform float repeats=6.4;
uniform float thread_density=167.;
uniform bool loomed=false;

float band(float a,float cut,float feather){
	return 1.-smoothstep(cut,cut+feather,abs(fract(a)-.5));
}
void fragment(){
	vec2 g=UV*repeats;
	vec2 h=fwidth(g);
	float w=band(g.x,.127,h.x);
	float f=band(g.y,.127,h.y);
	float pipe=band(g.x+.202,.014,h.x)+band(g.y-.204,.014,h.y);
	vec3 col=mix(warp,stripe,.43*(w+f));
	col=mix(col,piping,min(1.,pipe*.516));
	if(loomed){
		vec2 dist=vec2(1.27,1.021)-abs(UV);
		float edge=min(dist.x,dist.y);
		float frame=1.-smoothstep(.012,.019,abs(edge-.113));
		float border=1.-smoothstep(.016,.027,abs(edge-.216));
		float motif=abs(fract(UV.x*2.388)-.5)+abs(fract(UV.y*2.396)-.5);
		float thread=1.-smoothstep(.021,.057,abs(motif-.362));
		float band=1.-smoothstep(.002,.037,abs(motif-.181));
		col=mix(col,piping,.862*frame+.297*border+.33*thread);
		col=mix(col,stripe,.497*band);
	}
	float detail=1.-smoothstep(.1,.84,max(h.x,h.y)*thread_density/repeats);
	float yarn=cos((UV.x+UV.y)*thread_density*6.28)*.096;
	yarn+=sin((UV.x-UV.y)*thread_density*6.28)*.051;
	ALBEDO=col*(.935+yarn*detail);
	ROUGHNESS=.962;
}
