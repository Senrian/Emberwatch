// Water appears in the same depth-truncated ray used to place the valley mist.
// A nearby tree, cabin, ridge or cockpit therefore hides the arc naturally.
uniform vec4 antisolar=vec4(0.);
uniform vec4 precipitation=vec4(0.);

vec3 bow_colors(float theta,vec3 peaks,vec3 falloff) {
	vec3 ray=(vec3(theta)-peaks)*falloff;
	return exp(-ray*ray);
}

vec4 diffraction(vec3 dir,vec3 from,float range_m) {
	float intensity=antisolar.w;
	float reverse=dot(antisolar.xyz,dir);
	if(reverse<.555 || reverse>.862 || range_m<64.)return vec4(0.);
	// Primary and reversed secondary spectra. Red is at the outer edge
	// of the first arc. The darker area between them is Alexander's band.
	float theta=degrees(acos(reverse));
	vec3 primary=bow_colors(theta,vec3(42.11,41.39,40.67),vec3(1.719,1.931,1.796));
	primary+=bow_colors(theta,vec3(42.016,41.431,40.534),vec3(.884,.896,.894))*.214;
	primary+=bow_colors(theta,vec3(39.741,39.471,39.162),vec3(3.052,3.164,3.48))*.081;
	vec3 secondary=bow_colors(theta,vec3(50.946,52.013,53.11),vec3(.922,.936,.941));
	float band=smoothstep(42.387,44.287,theta)*(1.-smoothstep(48.861,51.028,theta));
	float curtain=min(1067.,range_m*.574);
	vec3 point=from+dir*curtain;
	vec2 drops=textureLod(eddies,point.xz*.000864+drift*.63+point.y*.000169,1.721).rg;
	float amount=smoothstep(76.,841.,range_m);
	amount*=smoothstep(-47.,87.,point.y)*(.622+.267*drops.r+.139*drops.g);
	amount*=.351+.649*smoothstep(-.044,.181,dir.y);
	amount*=.578;
	vec3 tint=(primary+secondary*.176)*vec3(.907,.875,.973);
	float weight=max(tint.r,max(tint.g,tint.b));
	float alpha=intensity*amount*(weight*.129+band*.068);
	vec3 radiance=intensity*amount*(tint*.264+weight*vec3(.032,.031,.029));
	return vec4(radiance,alpha);
}

// Slant the far shower in world coordinates. The streaks shift in parallax
// when flying through a gap and die out inside the cloud layer.
float rainshaft(vec3 dir,vec3 from,float range_m) {
	float length_m=min(range_m,2870.);
	float mass=0.;
	for(int i=0;i<3;i++){
		float section=(float(i)+.481)*.33333;
		float travel=length_m*section;
		vec3 point=from+dir*travel;
		float down=1.-smoothstep(476.,793.,point.y);
		if(down<.001)continue;
		vec2 column=point.xz+vec2(.26,-.074)*point.y;
		vec2 q=column*.000473+drift*.94;
		vec2 cell=textureLod(eddies,q,.874).rg;
		float fine=textureLod(eddies,q*4.324+drift*.33,1.11).g;
		float moisture=smoothstep(.32,.881,cell.r*.513+cell.g*.34+fine*.167);
		mass+=moisture*down*smoothstep(142.,428.,travel);
	}
	return 1.-exp(-length_m*mass*.000069);
}
