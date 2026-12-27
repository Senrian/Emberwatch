extends SceneTree
# A seam of exposed mudstone, a harder granite ledge and split slates.
# The low-resolution collision follows the same irregular, folded strata.
const DIR="res://assets/garden29/"
var rng=RandomNumberGenerator.new()
var noise=FastNoiseLite.new()
var vertices=PackedVector3Array()
var ink=PackedColorArray()
var normals=PackedVector3Array()
var columns=32
var rings=16
var levels=[]

func _initialize():
	rng.seed=214105
	noise.seed=58436
	noise.frequency=2.15
	noise.fractal_octaves=4
	for variant in 3:
		vertices.clear()
		normals.clear()
		ink.clear()
		levels=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
		match variant:
			0:
				shoal(Vector3(.0,.0,-.161),Vector3(2.93,1.21,1.34),.19,.013)
				shoal(Vector3(-1.74,.0,.12),Vector3(1.594,.78,.97),-.28,.197)
				shoal(Vector3(.628,.0,.89),Vector3(2.1,.472,.86),.12,.171)
			1:
				shoal(Vector3(.0,.0,-.121),Vector3(2.21,1.941,1.26),.027,.116)
				shoal(Vector3(-1.72,.0,-.139),Vector3(1.43,1.138,1.17),-.18,.19)
				shoal(Vector3(1.1,.0,.913),Vector3(1.063,.91,.74),.153,.086)
				shoal(Vector3(-.51,.0,.764),Vector3(1.163,.733,.81),-.174,.113)
			2:
				for i in 5:
					var z=i*.637-1.3
					var v=Vector3(roll(1.52,2.942),roll(.981,1.72)-.38*z,roll(.341,.572))
					shoal(Vector3(roll(-.46,.39),.0,z),v,roll(-.13,.17),roll(.28,.67))
		save("shoal"+str(variant))
	quit()

func roll(a:float,b:float)->float:return rng.randf_range(a,b)
func cube(a:float,n:float)->float:return signf(a)*pow(absf(a),n)

func shoal(origin:Vector3,scale:Vector3,turn:float,tilt:float):
	var mark=vertices.size()
	var phase=roll(.0,TAU)
	var skew=roll(-.37,.362)
	var power=roll(.61,.914)
	for j in rings+1:
		var t=float(j)/rings
		var h=[-2.32,-1.47,-.87,-.531,-.24,-.197,-.119,.017,.37,.47,.516,.54,.817,.923,.971,.998,1.][j]
		var radius=[.67,.811,.786,.823,.913,.814,.911,1.,.974,.954,.857,.924,.915,.73,.51,.237,.00001][j]
		for i in columns:
			var u=float(i)/columns
			var theta=u*TAU+.03*h+phase
			var dim=Vector3(cube(cos(theta),power),.0,cube(sin(theta),power))
			var r3=sin(3.*theta+phase-.17*h)
			var r7=cos(7.*theta-phase+.13*h)
			var r11=sin(11.*theta+phase-.04*h)
			dim*=radius*(1.+.071*r3+.123*r7+.064*r11)
			dim.x+=h*skew*.173
			dim.z-=h*tilt*.43
			dim.y=h-.279*dim.z+tilt*dim.x
			var p=origin+(dim*scale).rotated(Vector3.UP,turn)
			var high=noise.get_noise_3d(p.x,p.y*.71,p.z)
			var striae=noise.get_noise_3d(p.x*.71,p.y*3.46,p.z*.59)
			var jitter=Vector3(.21*high,.152*striae,.169*high)
			p+=jitter
			vertices.append(p)
			normals.append(Vector3.ZERO)
			var dye=clampf(.71+.209*high+.23*striae,.0,1.)
			ink.append(Color(.56+.24*striae,.51+.43*high,dye,1.))
	for lod in 3:
		var step=1<<lod
		for j in range(0,rings,step):
			for i in range(0,columns,step):
				var a=mark+j*columns+i
				var b=mark+j*columns+(i+step)%columns
				var c=a+step*columns
				var d=b+step*columns
				for index in [a,b,c,c,b,d]:levels[lod].append(index)
				if lod==0:
					face(a,c,b)
					face(b,c,d)
	for i in range(mark,vertices.size()):
		if normals[i].length_squared()<.00001:normals[i]=Vector3.UP
		else:normals[i]=normals[i].normalized()

func face(a:int,b:int,c:int):
	var unit=(vertices[b]-vertices[a]).cross(vertices[c]-vertices[a]).normalized()
	normals[a]+=unit
	normals[b]+=unit
	normals[c]+=unit

func save(tag:String):
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=ink
	data[Mesh.ARRAY_INDEX]=levels[0]
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.046:levels[1],.126:levels[2]})
	var status=ResourceSaver.save(mesh,DIR+tag+".res",ResourceSaver.FLAG_COMPRESS)
	print(tag," ",status," ",levels.map(func(x):return x.size()/3)," ",mesh.get_aabb())
	var faces=PackedVector3Array()
	for index in levels[2]:faces.append(vertices[index])
	var body=ConcavePolygonShape3D.new()
	body.backface_collision=true
	body.set_faces(faces)
	ResourceSaver.save(body,DIR+tag+"_body.res",ResourceSaver.FLAG_COMPRESS)