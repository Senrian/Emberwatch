extends SceneTree
# A weathered rorqual washed ashore on the lee side of Whale Fall.
# Reconstruct the vertebrae first, then attach individual curved ribs
# at the transverse processes. A few ribs lie broken in the shingle.
const DIR="res://assets/garden29/"
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const AT=Vector3(1086.,-4.86,1906.)
const ROT=-.187
const Isles=preload("res://scripts/light_isles.gd")
const SIDE=2049
var rng=RandomNumberGenerator.new()
var noise=FastNoiseLite.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var dye=PackedColorArray()
var uv=PackedVector2Array()
var tiers=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
var data:PackedFloat32Array
var fragments=[]
var path=[]
var radius=[]
var brine=.0

func _initialize():
	var file=FileAccess.open("res://assets/highroad/cordillera.land",FileAccess.READ)
	data=file.get_buffer(4*SIDE*SIDE).to_float32_array()
	var roads=file.get_buffer(SIDE*SIDE)
	file.close()
	Isles.raise_isles(data,roads,SIDE)
	rng.seed=307411
	noise.seed=47183
	noise.frequency=3.81
	noise.fractal_octaves=3
	spine()
	thorax()
	skull()
	for piece in fragments:chip(piece[0],piece[1],piece[2])
	save()
	quit()

func roll(a:float,b:float)->float:return rng.randf_range(a,b)

func sand(x:float,z:float)->float:
	var p=Vector3(x,.0,z).rotated(Y,ROT)+AT
	var a=p.x*.25+1024.
	var b=p.z*.25+1024.
	var j=int(b)*SIDE+int(a)
	a-=floorf(a)
	b-=floorf(b)
	var h=data[j+1]
	var k=data[j+SIDE]
	if a+b<1.:
		return data[j]*(1.-a-b)+a*h+k*b-AT.y
	else:
		return data[j+SIDE+1]*(a+b-1.)+h*(1.-b)+k*(1.-a)-AT.y

func add(p:Vector3,normal:Vector3,u:float,t:float,bleach:float):
	vertices.append(p)
	normals.append(normal.normalized())
	var air=smoothstep(-.03,1.91,p.y-sand(p.x,p.z))
	var salt=.52+.43*noise.get_noise_3dv(p)
	dye.append(Color(bleach,salt,air,1.))
	uv.append(Vector2(u,t))

func grid(start:int,rows:int,sides:int,depth:int):
	for lod in depth:
		var step=1<<lod
		var ring=mini(step,maxi(1,sides/4))
		for i in range(0,rows,step):
			for j in range(0,sides,ring):
				var a=start+i*sides+j
				var b=start+i*sides+(j+ring)%sides
				var fly=mini(step,rows-i)*sides
				for k in [a,b,a+fly,b,b+fly,a+fly]:tiers[lod].append(k)

func shaft(line:Array,widths:Array,aspect:float,sides:int,depth:int=3):
	var mark=vertices.size()
	var bars=line.size()-1
	var edge=Y
	var distance=.0
	var rot=roll(.0,TAU)
	var bleach=roll(.44,.91)
	for i in line.size():
		var t=float(i)/bars
		var p=line[i]
		var tangent=(line[mini(i+1,bars)]-line[maxi(i-1,0)]).normalized()
		if i==0 and absf(tangent.dot(edge))>.83:edge=X
		var axis=tangent.cross(edge).normalized()
		edge=axis.cross(tangent).normalized()
		if i>0:distance+=line[i].distance_to(line[i-1])
		for j in sides:
			var u=float(j)/sides
			var a=TAU*u+.16*t+rot
			var dir=axis*sin(a)+edge*cos(a)*aspect
			var normal=(axis*sin(a)+edge*cos(a)/aspect).normalized()
			var ridges=.061*sin(5.*a+2.4*t)+.039*cos(7.*a-1.52*t)+.032*sin(11.*a-.74*t)
			var q=p+dir*widths[i]*(1.+ridges)
			var worn=noise.get_noise_3d(q.x,q.y,q.z)
			add(q+dir*(widths[i]*.105*worn),normal,u,distance,bleach)
	grid(mark,bars,sides,depth)

func joint(p:Vector3,q:Vector3,r:float,aspect:float,sides:int,depth:int=3):
	var points=[]
	var sizes=[]
	for t in [.0,.037,.173,.39,.57,.772,.936,.982,1.]:
		points.append(p.lerp(q,t))
		sizes.append((.001+pow(maxf(.0,sin(t*PI)),.341))*r)
	shaft(points,sizes,aspect,sides,depth)

func spine():
	var prior=-8.83
	var offset=.0
	for i in 27:
		var t=i/26.
		var x=prior+lerpf(.272,.478,smoothstep(.0,.44,t))
		var z=.37*sin(x*.537)+.075*cos(x*1.29)
		var y=sand(x,z)+.159+roll(-.09,.07)
		if i:y=lerpf(y,offset,.34)
		offset=y
		var p=Vector3(x,y,z)
		var length=x-prior
		var r=.177+.107*sin(PI*(.7*t+.11))
		var points=[]
		var sizes=[]
		for j in 9:
			var u=[.0,.037,.084,.31,.517,.732,.928,.978,1.][j]
			var a=p+X*length*(u-.5)*.941
			a.y+=.034*cos(i*.47)*u
			points.append(a)
			sizes.append(r*[.003,.853,1.,.823,.73,.837,1.,.89,.003][j])
		shaft(points,sizes,1.02,12)
		for side in [-1.,1.]:
			var tip=p+Z*side*(r*1.89)+Vector3(-.091,.043,.0)
			joint(p,tip,r*.493,.79,8,2)
		path.append(p)
		radius.append(r)
		prior=x

func thorax():
	for j in 14:
		var i=26-j
		var t=float(j)/13.
		var station=path[i]
		var width=1.42+.518*sin(PI*(t*.84+.09))
		var rise=1.53+1.47*sin(PI*(t*.83+.063))
		for side in [-1.,1.]:
			if side>0. and j in [2,12]:continue
			var p=station+Z*side*(radius[i]+.027)
			p.y+=.074
			var extent=roll(.87,1.04)
			var press=(.071+t*.207)*side
			var q=p+Z*side*width+X*.087
			q.y+=.214
			var b=q+Y*rise*.83-X*(.086+.36*t)
			b.z+=press
			var top=station+Z*side*(.58+.67*t)+Y*rise-X*(.09+t*.786)
			if side<0.:
				top.z+=.36
				top.y+=.07
			top+=Vector3(roll(-.073,.093),roll(-.171,.123),roll(-.135,.118))
			var broken=j in [0,4,11] if side>0. else j in [2,7,9,12]
			if broken:extent=roll(.31,.68)
			if j==13:extent*=.59
			var points=[]
			var sizes=[]
			for k in 17:
				var u=k/16.
				var f=extent*u
				var bone=p.bezier_interpolate(q,b,top,f)
				var r=lerpf(.139,.077,f)*(.86+.17*cos(f*TAU))
				if k==0 or k==16:r*=.007
				if k==2 or k==15:r*=1.38
				points.append(bone)
				sizes.append(r)
			shaft(points,sizes,1.23,12)
			if broken:
				fragments.append([p.x-.305,side*width*roll(1.14,1.44),roll(.42,1.17)])
	for j in 9:fragments.append([roll(-1.,4.74),roll(1.76,3.16),roll(.227,.381)])

func skull():
	var p=path[-1]+.217*X
	p.y=sand(p.x,p.z)+.316
	joint(p-X*.33,p+X*1.39,.824,.764,20)
	for side in [-1.,1.]:
		var cheek=p+Vector3(.77,.03,side*1.36)
		joint(p+X*.26,cheek,.447,.691,16)
		joint(cheek-X*.047,p+Vector3(2.36,-.06,side*.437),.193,.584,12)
		var base=p+Vector3(.35,.184,side*.39)
		var tip=p+Vector3(4.97,.0,side*.079)
		tip.y=sand(tip.x,tip.z)+.07
		var points=[]
		var sizes=[]
		for i in 17:
			var t=i/16.
			var s=base.lerp(tip,t)
			s.y+=.34*sin(PI*t)
			s.z+=side*.132*sin(PI*t)
			points.append(s)
			sizes.append(.003+.457*pow(sin(t*PI)*.999+.0001,.246)*pow(1.-t,.512))
		shaft(points,sizes,.66,16)
		# A separated lower jaw, resting along each side of the rostrum.
		var jaw=p+Vector3(.2,-.164,side*.91)
		var q=p+Vector3(1.46,.0,side*1.82)
		var b=p+Vector3(4.34,.0,side*1.18)
		var end=p+Vector3(5.16,.0,side*.17)
		points=[]
		sizes=[]
		for i in 17:
			var t=i/16.
			var jawbone=jaw.bezier_interpolate(q,b,end,t)
			jawbone.y=sand(jawbone.x,jawbone.z)+.102-.053*sin(PI*t)
			points.append(jawbone)
			sizes.append(.001 if i in [0,16] else .186*(1.-.46*t+.61*exp(-12.*t)))
		shaft(points,sizes,1.29,12)

func chip(x:float,z:float,length:float):
	var axis=X.rotated(Y,roll(-1.37,1.31))
	var points=[]
	var sizes=[]
	for i in 9:
		var t=i/8.
		var p=Vector3(x,.0,z)+axis*(t*length)
		p.y=sand(p.x,p.z)+.067*sin(t*PI)
		points.append(p)
		sizes.append(.062*minf(1.,length*3.) if i in range(1,8) else .0001)
	shaft(points,sizes,1.21,8,2)

func save():
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=dye
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=tiers[0]
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.034:tiers[1],.081:tiers[2]})
	var status=ResourceSaver.save(mesh,DIR+"whalefall.res",ResourceSaver.FLAG_COMPRESS)
	print(status," ",tiers.map(func(x):return x.size()/3)," ",mesh.get_aabb())
	var faces=PackedVector3Array()
	for id in tiers[2]:faces.append(vertices[id])
	var shape=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	ResourceSaver.save(shape,DIR+"whalefall_body.res",ResourceSaver.FLAG_COMPRESS)