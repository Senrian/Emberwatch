// Village streets share the road survey with the vehicle simulation. All
// dimensions below are metres. In the channel XY are along/across the road.
// Z is a stable town id. W is one for an island settlement.
float curb_band(float x,float r,float width) {
	return 1.-smoothstep(r-width,r+width,abs(x));
}

vec3 high_street(vec3 colour,vec4 street,float grain,float paving_share,float span,
                 float road_share,float distance_m,float pixel) {
	float along=street.x;
	float side=abs(street.y);
	float stop=abs(along);
	float id=street.z;
	float island=street.w;
	float near_fade=(1.-smoothstep(88.,131.,stop))*(1.-smoothstep(61.,114.,distance_m));
	float width=clamp(pixel,.0021,.208);
	float detail=1.-smoothstep(.017,.063,width);
	float center=abs(along-(mod(id,3.)-1.)*18.);
	vec3 stone_tone=mix(vec3(.875,.945,1.07),vec3(1.12,1.047,.962),island);

	if(side<4.48 && road_share>.01) {
		// Braking marks, a scuffed crossing and approach bars. Use the
		// visible road mask so the paint cannot continue across a turnout.
		float tendency=abs(abs(side-2.11)-.776);
		float abrasion=curb_band(tendency,.107,width+.03)*(1.-smoothstep(2.,15.,center));
		colour*=1.-.19*abrasion*near_fade;
		float zebra=curb_band(abs(mod(street.y+.365,.73)-.365),.226,width)
			*curb_band(center,1.792,width)*curb_band(span,3.729,width);
		float approach=curb_band(center-4.387,.154,width)*curb_band(span-2.,1.729,width)
			*step(.0,(along-(mod(id,3.)-1.)*18.)*street.y);
		float wear=.85-.18*abrasion-.25*smoothstep(.54,.83,grain);
		vec3 paint=vec3(.728,.708,.641)*(.8+.252*grain);
		colour=mix(colour,paint,near_fade*road_share*max(zebra,approach)*wear);
		return colour;
	}
	if(paving_share<.025 && side>5.77)return colour;
	if(side<=5.17 && side>=4.43) {
		// Granite channel and kerb with real gaps, short sections and
		// recessed storm grates, staggered on each side of the road.
		float rim=curb_band(side-4.936,.116,width);
		float joint=abs(mod(along+.632,1.264)-.632);
		float damp=curb_band(side-4.67,.177,width);
		vec3 rock=vec3(.202,.206,.20)*(.617+.893*grain)*stone_tone;
		vec3 curb=mix(rock*.78,rock*1.53,rim);
		curb*=1.-.394*damp;
		curb*=1.-.61*curb_band(joint,.014,width)*detail;
		curb*=1.-.29*curb_band(side-5.079,.019,width);
		curb+=vec3(.092)*curb_band(side-4.847,.021,width)*detail;
		float grid=mod(along+(street.y<.0?3.36:11.2),15.49);
		float hole=curb_band(grid-.84,.39,width)*curb_band(side-4.66,.151,width);
		if(hole>.001){
			float slot=curb_band(mod(grid,.069)-.0345,.021,width)*curb_band(side-4.66,.112,width);
			curb=mix(curb,vec3(.073,.061,.046)*(.64+.85*grain)*(1.-.932*slot),hole);
		}
		float cutoff=curb_band(side-4.8,.354,width);
		return mix(colour,curb,near_fade*cutoff);
	}
	vec3 local=colour*stone_tone;
	float edge=abs(side-6.47);
	if(edge<1.24) {
		float band=curb_band(edge,.831,width);
		float row=floor(side/.187);
		vec2 unit=vec2(.363,.187);
		vec2 seam=abs(mod(vec2(along+mod(row,2.)*.1815,side),unit)-unit*.5);
		float mortar=max(smoothstep(.171-width,.181+width,seam.x),smoothstep(.084-width,.094+width,seam.y));
		float chip=atmosphere_hash(vec2(row,floor((along+mod(row,2.)*.1815)/.363)));
		vec3 block=mix(vec3(.168,.163,.157),vec3(.251,.149,.104),island)*(.61+.509*grain+.422*chip);
		block*=1.-.32*detail*mortar;
		float border=curb_band(edge-.854,.044,width);
		local=mix(local,block,.817*band);
		local=mix(local,vec3(.087,.09,.081),.58*border);
	}
	if(island>.5 && side>8.77 && side<21.53 && stop<49.) {
		// Two-tone limestone wave inlaid into the waterfront promenades.
		float wave=side-12.2-.61*sin(along*.633+id);
		float wave_line=max(curb_band(wave,.134,width),curb_band(wave-.441,.063,width));
		float inset=(1.-smoothstep(39.,46.,stop))*wave_line;
		local=mix(local,vec3(.046,.057,.061)*(.63+.71*grain),.82*inset);
	}
	return mix(colour,local,near_fade*paving_share);
}
