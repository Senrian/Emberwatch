extends SceneTree
# Generate the outside and underside of a limestone sea window and the
# rounded and fractured ends of the neighbouring stacks. Coordinates for
# the two stations at either foot extend below the waterline.
const OUTER=[
	Vector2(-52,-10),Vector2(-48,4),Vector2(-44,16),Vector2(-37,27),Vector2(-38,34),
	Vector2(-34,41),Vector2(-32,46),Vector2(-26,54),Vector2(-17,49),
	Vector2(-13,41.5),Vector2(-9,39),Vector2(-6,35),Vector2(2,34),
	Vector2(9,35),Vector2(15,39),Vector2(17,34),Vector2(22,31),
	Vector2(26,23),Vector2(36,17),Vector2(43,3),Vector2(49,-11)]
const INNER=[
	Vector2(-14,-10),Vector2(-12,5),Vector2(-11,12),Vector2(-12,16),Vector2(-11,19),
	Vector2(-10,21),Vector2(-9,22),Vector2(-8,23.6),Vector2(-7,23.8),
	Vector2(-6,24.5),Vector2(-4,24.9),Vector2(-2,25.6),Vector2(.3,25.1),
	Vector2(3,24.2),Vector2(6,22.7),Vector2(9,21.1),Vector2(9.7,18),
	Vector2(14,13),Vector2(14.8,9),Vector2(12,4),Vector2(11,-11)]
const SHAPE=[17.,16.,13.,11.,11.3,10.7,9.7,8.9,7.6,7.,6.,5.6,5.3,7.2,6.3,6.4,9.,9.1,11.,13.,16.]
const DIR="res://assets/garden29/"
var v=PackedVector3Array()
var n=PackedVector3Array()
var uv=PackedVector2Array()
var color=PackedColorArray()
var axis=PackedVector3Array()
var jag=FastNoiseLite.new()
var cleft=FastNoiseLite.new()
var rows=0
var sides=0

func _initialize():
	jag.seed=483733
	jag.frequency=.134
	jag.fractal_octaves=5
	jag.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cleft.seed=73412
	cleft.frequency=.088
	cleft.fractal_octaves=3
	cleft.noise_type=FastNoiseLite.TYPE_PERLIN
	rows=161
	sides=76
	for i in rows:
		var t=(OUTER.size()-1)*float(i)/(rows-1)
		var first=mini(floori(t),OUTER.size()-2)
		var a=OUTER[first].lerp(OUTER[first+1],t-first)
		var b=INNER[first].lerp(INNER[first+1],t-first)
		var width=lerpf(SHAPE[first],SHAPE[first+1],t-first)
		var mid=(a+b)*.5
		var shift=1.85*sin(t*.79)+1.05*cos(t*1.78)
		var ray=(a-b).normalized()
		for j in sides:
			var phi=TAU*j/sides
			var u=_curve(cos(phi),.819)
			var k=_curve(sin(phi),.783)
			var p=b.lerp(a,u*.5+.5)
			var q=Vector3(p.x,p.y,shift+k*width)
			var dir=Vector3(ray.x*u,ray.y*u,k).normalized()
			var stretch=lerpf(.67,1.43,smoothstep(.0,.8,u))
			var displaced=_wear(q,dir,stretch)
			v.append(displaced)
			axis.append(dir)
			uv.append(Vector2(t,phi))
			color.append(Color(.5+.41*k,u*.5+.5,clampf(.5+(q-displaced).dot(dir)*.12,.01,1.),1.))
	commit("sea_window")
	for j in 2:spire(j)
	quit()

func _curve(x:float,power:float)->float:return signf(x)*pow(absf(x),power)

func _wear(p:Vector3,normal:Vector3,scale:float)->Vector3:
	var tectonic=cleft.get_noise_3dv(p*Vector3(.63,.71,.71))
	var fault=jag.get_noise_3dv(p*Vector3(.53,1.16,.42))
	var crown=jag.get_noise_3dv(p*Vector3(.83,.39,1.21))
	var elevation=p.y+.065*p.x-.21*p.z+fault*.71
	var bed=.5+.5*sin(elevation*2.13)
	var seam=cleft.get_noise_3dv(p*Vector3(.41,3.17,.71))
	var chips=pow(1.-absf(jag.get_noise_3dv(p*2.46)),3.)
	var deep=1.-smoothstep(.0,.156,absf(cleft.get_noise_3dv(p*Vector3(1.16,.358,1.05))))
	var mass=2.36*tectonic+1.39*crown+1.376*fault+.51*seam+.28*bed-.51*chips-.51*deep
	return p+normal*mass*scale+Vector3(.77*tectonic,.52*seam,.68*fault)*scale

func spire(index:int):
	rows=77
	sides=56
	for i in rows:
		var f=float(i)/(rows-1)
		var phase=f*TAU
		var shift=Vector3(2.31*sin(phase*.74+index)+3.7*f,-11.+f*47.,1.74*sin(phase*1.41))
		var section=pow(1.-f,.36)*(1.+.164*sin(phase*1.47)+.11*cos(phase*3.11+.53))
		if index==1:
			shift.x=3.9*sin(phase*.52)
			section=pow(1.-f,.18)*(1.+.104*sin(phase*2.7)+.067*cos(phase*4.23))
		for j in sides:
			var angle=j*TAU/sides
			var contour=1.+.156*sin(angle*3.+index)+.137*cos(angle*5.+phase*.31)+.052*sin(angle*9.)
			var dir=Vector3(cos(angle),.0,sin(angle))
			var outer=dir*Vector3(14.,0.,10.)*contour
			var p=outer*section+shift
			if f>.89:dir=dir.lerp(Vector3.UP,smoothstep(.89,1.,f)).normalized()
			if f>.5:p.y+=section*(.31*outer.x+.17*outer.z)*smoothstep(.5,.95,f)
			var q=_wear(p,dir,1.13)
			v.append(q)
			axis.append(dir)
			uv.append(Vector2(f,angle))
			color.append(Color(.5+.25*dir.x,f,clampf(.5+(p-q).dot(dir)*.15,.01,1.),1.))
	commit("stack"+str(index))

func topology(stride:int)->PackedInt32Array:
	var index=PackedInt32Array()
	for i in range(0,rows-1,stride):
		for j in range(0,sides,stride):
			var a=i*sides+j
			var b=i*sides+(j+stride)%sides
			var c=a+stride*sides
			var d=b+stride*sides
			for point in [a,c,b,b,c,d]:index.append(point)
	return index

func commit(name:String):
	for i in rows:
		for j in sides:
			var p=i*sides+j
			var a=v[i*sides+(j+1)%sides]-v[i*sides+(j+sides-1)%sides]
			var b=v[mini(i+1,rows-1)*sides+j]-v[maxi(i-1,0)*sides+j]
			var normal=a.cross(b).normalized()
			if normal.dot(axis[p])<.0:normal=-normal
			n.append((normal+.23*axis[p]).normalized())
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=n
	arrays[Mesh.ARRAY_COLOR]=color
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=topology(1)
	var mesh=ArrayMesh.new()
	var hull=topology(4)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.199:topology(2),.44:hull})
	var faces=PackedVector3Array()
	for point in hull:faces.append(v[point])
	var shell=ConcavePolygonShape3D.new()
	shell.backface_collision=true
	shell.set_faces(faces)
	var ok=ResourceSaver.save(mesh,DIR+name+".res",ResourceSaver.FLAG_COMPRESS)
	var solid=ResourceSaver.save(shell,DIR+name+"_body.res",ResourceSaver.FLAG_COMPRESS)
	print(name," ",ok,"/",solid," triangles ",arrays[Mesh.ARRAY_INDEX].size()/3," contact ",hull.size()/3," ",mesh.get_aabb())
	v.clear()
	n.clear()
	uv.clear()
	color.clear()
	axis.clear()
