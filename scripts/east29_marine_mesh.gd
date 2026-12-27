extends "res://scripts/east29_parts.gd"
# Circular rolled steel and fairings share one revolved shell. Radius,
# cross-section offset and taper are independent at every station.
var shapes={}
var deck
var hull
var fins={}
var towers={}
var bands={}
var steel
var stripe

func _init(parent):
	super(parent)
	steel=StandardMaterial3D.new()
	steel.vertex_color_use_as_albedo=true
	steel.metallic=.34
	steel.roughness=.44
	stripe=steel.duplicate()
	stripe.metallic=.12
	stripe.roughness=.74

func vertex(st,point,uv,color):
	st.set_uv(uv)
	st.set_color(Color(color))
	st.add_vertex(point)

func surface(points,sections:int,colors:Array,smooth=true,flip=false):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in range(points.size()-1):
		var shade=colors[mini(n,colors.size()-1)]
		st.set_smooth_group(0 if smooth else n)
		for i in sections:
			var j=(i+1)%sections
			var u=float(i)/sections
			var h=float(n)/(points.size()-1)
			var ix=1./sections
			var iy=1./(points.size()-1)
			var p=[points[n][i],points[n][j],points[n+1][j],points[n+1][i]]
			var uv=[Vector2(u,h),Vector2(u+ix,h),Vector2(u+ix,h+iy),Vector2(u,h+iy)]
			for k in ([0,2,1,2,0,3] if flip else [0,1,2,2,3,0]):
				vertex(st,p[k],uv[k],shade)
	st.index()
	st.generate_normals()
	var mesh=st.commit()
	return mesh

func revolve(id,profile,colors,sides=36):
	if shapes.has(id):return shapes[id]
	var points=[]
	for row in profile:
		var ring=PackedVector3Array()
		for n in sides:
			var a=TAU*n/sides
			ring.append(Vector3(cos(a)*row[1],row[0],sin(a)*row[1]))
		points.append(ring)
	var mesh=surface(points,sides,colors,false)
	shapes[id]=mesh
	return mesh

func blade():
	if shapes.has("airfoil"):return shapes.airfoil
	# Chord, twist and pre-bend from the cast hub out to the red tip.
	var stations=[
		[.76,1.08,1.04,.0,.0,26.],[2.44,1.11,1.04,.0,.0,25.],[4.5,1.42,.96,-.16,.03,23.],
		[6.81,2.53,.72,-.48,.038,19.],[10.42,3.21,.55,-.68,.055,15.],
		[13.9,3.16,.42,-.68,.088,12.],[21.,2.38,.32,-.33,.28,8.2],
		[27.,1.92,.24,-.18,.74,5.6],[32.,1.6,.19,.21,1.18,3.1],[34.,1.42,.15,.32,1.43,2.8],
		[35.7,1.04,.131,.47,1.75,1.3],[36.8,.62,.087,.61,1.96,.3],[37.2,.12,.036,.694,2.12,.1]]
	var points=[]
	var colors=[]
	for row in stations:
		var ring=PackedVector3Array()
		for i in 16:
			var a=TAU*i/16.
			var x=cos(a)
			var z=sin(a)
			var q=Vector2(x*row[1]*.5,z*row[2]*.5*(1.-x*.52*smoothstep(2.,5.,row[0]))).rotated(deg_to_rad(row[5]))
			ring.append(Vector3(row[3]+q.x,row[0],row[4]+q.y))
		points.append(ring)
		colors.append("d54932" if row[0]>=34. or row[0]==27. else "ecf0eb")
	shapes.airfoil=surface(points,16,colors,true)
	return shapes.airfoil

func torus(id,radius,wire,sides=40):
	if shapes.has(id):return shapes[id]
	var ring=[]
	for j in 7:
		var a=j*TAU/6.
		ring.append([sin(a)*wire*.5,radius+cos(a)*wire*.5])
	return revolve(id,ring,["5e6b6f"],sides)

func component(parent,mesh,p,dist,basis=Basis.IDENTITY,material=null):
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.transform=Transform3D(basis,p)
	n.material_override=material if material else steel
	n.visibility_range_end=dist
	n.visibility_range_end_margin=minf(60.,dist*.061)
	parent.add_child(n)
	return n

func freighter():
	if hull:return hull
	# Each longitudinal station records beam, sheer and keel. The bow
	# flares out near deck level and narrows at the bulb below the water.
	var stations=[[-92.,.37,8.33,-3.],[-89.,2.37,8.14,-5.5],[-82.,7.33,7.8,-6.3],[-72.,11.88,7.19,-6.75],
		[-56.,14.,6.6,-7.11],[-28.,14.,6.6,-7.11],[22.,14.,6.6,-7.11],[66.,13.76,6.58,-6.77],
		[79.,13.2,6.63,-5.4],[84.,12.23,6.75,-3.24],[85.48,11.81,6.75,-2.9],[86.,10.35,6.75,-2.42],[86.04,.01,6.75,-2.3]]
	var rings=[]
	for row in stations:
		var b=row[1]
		var h=row[2]
		var y=row[3]
		var z=row[0]
		var ring=PackedVector3Array()
		for p in [Vector2(-b*.86,y),Vector2(-b*.96,y+.58),Vector2(-b,.53),Vector2(-b,.62),Vector2(-b,.96),Vector2(-b,1.04),Vector2(-b,h-.27),
			Vector2(-b*.99,h),Vector2(.0,h),Vector2(b*.99,h),Vector2(b,h-.27),Vector2(b,1.04),Vector2(b,.96),Vector2(b,.62),Vector2(b,.53),
			Vector2(b*.96,y+.58),Vector2(b*.86,y),Vector2(.0,y)]:
			ring.append(Vector3(p.x,p.y,z-(h-p.y)*.18*smoothstep(78.,86.,z)))
		rings.append(ring)
	var mesh=surface(rings,18,["294555"],true,false)
	var arrays=mesh.surface_get_arrays(0)
	var verts=arrays[Mesh.ARRAY_VERTEX]
	var colors=arrays[Mesh.ARRAY_COLOR]
	for i in colors.size():
		if verts[i].y<.55:colors[i]=Color("932c22")
		elif verts[i].y<=.99:colors[i]=Color("242929")
		if verts[i].y>=6.52:colors[i]=Color("4a6064")
	arrays[Mesh.ARRAY_COLOR]=colors
	hull=ArrayMesh.new()
	hull.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return hull
