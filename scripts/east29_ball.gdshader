shader_type spatial;
render_mode diffuse_burley;
varying vec3 point;
uniform vec3 leather:source_color=vec3(0.71,0.255,0.065);
float hash(vec2 p){return fract(sin(dot(p,vec2(175.7,342.2)))*1775.26);}
void vertex(){point=VERTEX;}
void fragment(){
	vec3 n=normalize(point);
	vec2 uv=vec2(atan(n.x,n.z)/6.283185+.5,asin(clamp(n.y,-1.,1.))/3.141593+.5);
	vec2 grid=uv*vec2(253.,126.);
	grid.x+=.5*mod(floor(grid.y),2.);
	vec2 cell=fract(grid)-.5;
	float bump=(.088-dot(cell,cell))*8.;
	float pips=smoothstep(-.91,.304,bump)*(1.-smoothstep(.72,3.,length(fwidth(grid))));
	float seam=min(min(abs(n.x),abs(n.z)),abs(abs(n.y)-.615-.293*(n.x*n.x-n.z*n.z)));
	float width=max(.002,fwidth(seam));
	float join=1.-smoothstep(.011-width,.019+width,seam);
	float roller=1.-smoothstep(.026,.045,seam);
	float grain=hash(floor(grid));
	vec3 tint=leather*mix(.77,1.12,grain)*(.84+.22*pips);
	ALBEDO=mix(tint*(1.-roller*.45),vec3(.0064,.0048,.004),join);
	ROUGHNESS=.84-.16*pips+.14*join;
	vec3 dpdx=dFdx(VERTEX);
	vec3 dpdy=dFdy(VERTEX);
	vec3 ex=cross(dpdy,NORMAL);
	vec3 ey=cross(NORMAL,dpdx);
	float d=dot(dpdx,ex);
	float height=.00027*pips-.00106*roller;
	vec3 axis=ex*dFdx(height)+ey*dFdy(height);
	NORMAL=normalize(NORMAL-sign(d)*axis/max(abs(d),0.00000002));
}
