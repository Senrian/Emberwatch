shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
uniform float strength=0.;
uniform float phase=0.;
void vertex(){
	float u=UV.x;
	float t=TIME*.19+phase;
	VERTEX.x+=3.75*sin(u*21.3+t)+1.03*cos(u*43.3-t);
	VERTEX.y+=3.66*sin(u*13.+t)+1.06*sin(u*31.-t*1.3);
	VERTEX.z+=5.34*sin(u*17.+t);
}
void fragment(){
	float u=UV.x;
	float t=TIME*.133+phase;
	float y=UV.y+.025*sin(u*41.+t)+.019*sin(u*96.-t);
	float core=smoothstep(.012,.112,y)*(1.-smoothstep(.09,.96,y));
	float streak=.845+.116*sin(u*264.-t*9.)+.08*sin(u*634.+t);
	float undulation=.69+.23*sin(u*24.-t*3.)+.103*sin(u*73.+t*3.3);
	float ridge=exp(-abs(y-.071)*61.);
	float fade=smoothstep(.0,.18,u)*(1.-smoothstep(.83,1.,u));
	vec3 color=mix(vec3(.067,.957,.587),vec3(.182,.394,.966),smoothstep(.08,.46,y));
	color=mix(color,vec3(.875,.226,.61),smoothstep(.27,.83,y));
	ALBEDO=color*(.98+.67*ridge);
	ALPHA=(core*.74+ridge*.084)*strength*fade*streak*undulation;
}
