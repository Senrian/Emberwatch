shader_type spatial;
uniform sampler2D oxide: source_color, filter_linear_mipmap_anisotropic;
void fragment(){
	vec2 uv=UV;
	vec3 patina=texture(oxide,uv*vec2(1.72,.73)).rgb;
	float streak=texture(oxide,uv*vec2(4.33,.614)+.82).g;
	vec2 border=min(uv,1.-uv);
	float edge=1.-smoothstep(.0,.018,min(border.x,border.y));
	float cast=smoothstep(.42,.86,patina.r+streak*.46);
	float pitting=cast*.081+edge*(.057+patina.b*.54);
	float scale=.936+patina.g*.231+streak*.112;
	ALBEDO=mix(COLOR.rgb*scale,vec3(.137,.099,.062),pitting);
	ROUGHNESS=clamp(.359+cast*.236-patina.r*.091,.274,.691);
	METALLIC=.462;
	SPECULAR=.41;
	CLEARCOAT=.39;
	CLEARCOAT_ROUGHNESS=.42;
}
