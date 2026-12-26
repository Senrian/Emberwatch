extends RefCounted

static func loaf():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bands=43
	var sides=26
	for band in bands+1:
		var ax=-1.+band*2./bands
		var scale=sqrt(maxf(.0001,1.-pow(absf(ax),2.871)))
		for j in sides+1:
			var angle=j*TAU/sides
			var theta=cos(angle)
			var sz=scale*sin(angle)
			var split=.0
			if theta>.3:
				for n in 4:
					var center=(n-1.5)*.424+sz*.231+.018*cos(sz*7.13)
					var distance=absf(ax-center)
					split+=exp(-distance*distance/.006)*smoothstep(.374,.863,theta)
			var section=scale*theta-.129*split
			section=section if section>.0 else section*.287
			var y=.023+section*.089+.0016*sin(angle*6.+ax*13.5)
			var position=Vector3(ax*.211,y,sz*.118+.002*sin(ax*16.))
			st.set_uv(Vector2(.5+.5*ax,.5+.5*sz))
			st.set_color(Color(split,clampf(section,.0,1.),.0))
			st.add_vertex(position)
			if band>0 and j>0:
				var idx=(band-1)*(sides+1)+j-1
				var next=idx+sides+1
				for t in [idx,next,idx+1,idx+1,next,next+1]:st.add_index(t)
	st.generate_normals()
	return st.commit()
