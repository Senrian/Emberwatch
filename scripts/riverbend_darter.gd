extends RefCounted
# One watertight thorax, paired compound eyes, four separately hinged wings
# and nine abdominal segments. All dimensions below are in metres.
var st=SurfaceTool.new()

func _ball(center:Vector3,span:Vector3,c:Color):
	var rows=4
	var slices=7
	for i in rows:
		for j in slices:
			for u in [0,2,1,2,3,1]:
				var t=PI*(i+u/2)/rows
				var phi=TAU*(j+u%2)/slices
				var n=Vector3(cos(phi)*sin(t),cos(t),sin(phi)*sin(t))
				st.set_normal((n/span).normalized())
				st.set_color(c)
				st.set_uv(Vector2.ZERO)
				st.set_uv2(Vector2.ZERO)
				st.add_vertex(center+span*n)

func _wing(side:float,second:bool):
	var z=.007 if second else -.002
	var width=.00423 if second else .0033
	for j in 9:
		for k in [0,2,1,2,3,1]:
			var t=(j+float(k/2))/9.
			var edge=float(k%2)
			var arc=pow(sin(PI*clampf(t,.001,.999)),.59)
			var trail=t*(.0117 if second else -.0056)
			var p=Vector3(side*(.0017+t*(.0418 if second else .045)),.0005+arc*.0014,z+trail+(edge-.41)*width*2.*arc)
			st.set_normal(Vector3.UP)
			st.set_color(Color(.349,.563,.497))
			st.set_uv2(Vector2(z,2. if second else 1.))
			st.set_uv(Vector2(t,edge))
			st.add_vertex(p)

func make(bank)->ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ebony=Color(.012,.023,.028)
	var blue=Color(.017,.351,.534)
	_ball(Vector3.ZERO,Vector3(.0043,.0037,.009),ebony)
	_ball(Vector3(.0,.0015,-.0007),Vector3(.004,.0033,.0057),blue)
	_ball(Vector3(.0,.0003,-.0107),Vector3(.0047,.0039,.0047),ebony)
	for side in [-1.,1.]:
		_ball(Vector3(.0027*side,.0017,-.0119),Vector3(.0028,.003,.0033),Color(.019,.125,.144))
		_wing(side,false)
		_wing(side,true)
	for j in 9:
		var width=.00221-j*.000106
		_ball(Vector3(.0,.0008*sin(j*.28),.0085+j*.0053),Vector3(width,width,.00348),ebony if j in [0,3,6,8] else blue)
	st.index()
	var m=bank._wind(preload("res://scripts/riverbend_darter.gdshader"),true)
	st.set_material(m)
	return st.commit()
