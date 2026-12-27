extends SceneTree
# Storm-felled alder and a shorter pine snag. Peeling bark, split ends
# and bracket fungi use explicit surfaces rather than cutout planes.
const DIR="res://assets/garden29/"
const UP=Vector3.UP
const AXIS=Vector3.RIGHT
var rng=RandomNumberGenerator.new()
var v=PackedVector3Array()
var n=PackedVector3Array()
var uv=PackedVector2Array()
var shade=PackedColorArray()
var bands=[]
var length=.0
var girth=.0
var seed=.0

func _initialize():
	for kind in 2:
		rng.seed=546002+kind*67844
		v.clear()
		n.clear()
		uv.clear()
		shade.clear()
		bands=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
		length=3.12-.76*kind
		girth=.151+.037*kind
		seed=rng.randf_range(.0,TAU)
		trunk()
		rootball(11-kind*3)
		stubs(6-kind*2)
		if kind==0:
			for i in 14:
				var cluster=1.+float(i%3)*1.19
				var t=clampf(cluster*.23+roll(-.11,.11),.07,.9)
				var side=-1. if i%3==1 else 1.
				fungus(t,side,roll(.048,.111))
		save("alderfall" if kind==0 else "pinesnag")
	quit()

func roll(a:float,b:float)->float:return rng.randf_range(a,b)

func add(p:Vector3,normal:Vector3,u:float,b:float,family:float,tone:float,falloff:float=.0):
	v.append(p)
	n.append(normal.normalized())
	uv.append(Vector2(u,b))
	shade.append(Color(family,tone,falloff,1.))

func grid(start:int,rows:int,cols:int,limit:int=3):
	for lod in limit:
		var step=1<<lod
		for i in range(0,rows,step):
			for j in range(0,cols,step):
				var a=start+i*(cols+1)+j
				var b=a+mini(cols-j,step)
				var jump=mini(rows-i,step)*(cols+1)
				for k in [a,b,a+jump,b,b+jump,a+jump]:bands[lod].append(k)

func save(tag:String):
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=n
	data[Mesh.ARRAY_COLOR]=shade
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=bands[0]
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.013:bands[1],.047:bands[2]})
	var status=ResourceSaver.save(mesh,DIR+tag+".res",ResourceSaver.FLAG_COMPRESS)
	print(tag," ",status," ",bands.map(func(x):return x.size()/3)," ",mesh.get_aabb())

func axis(t:float)->Vector3:
	return Vector3(length*(t-.5),girth*(.71+.16*sin(seed+8.*t)),.084*sin(5.1*t+seed))

func limb(t:float)->float:
	return girth*(1.-.26*t+.43*exp(-21.*t)+.033*sin(17.*t+seed))

func spike(t:float,u:float)->Vector3:
	var a=TAU*u
	var grain=.053*sin(5.*a+t*3.8)+.037*cos(a*11.+t*12.)+.014*sin(23.*a+17.*t)
	var radius=limb(t)*(1.+grain)
	var jagged=pow(maxf(.0,t),17.)*(.037*sin(a*8.)+.026*sin(a*17.)+.103*pow(.5+.5*cos(a*3.),9.))
	return axis(t)+AXIS*jagged+Vector3(.0,sin(a),cos(a))*radius

func trunk():
	var start=v.size()
	for i in 21:
		var t=i/20.
		for j in 41:
			var u=j/40.
			var a=TAU*u
			var normal=Vector3(.024,sin(a),cos(a))+Vector3(.0,cos(a),-sin(a))*sin(a*5.+t*3.8)*.17
			add(spike(t,u),normal,u,t*length*.61,.05,.83+.158*sin(a*7.+t*.94))
	grid(start,20,40)
	for t in [.0,1.]:
		start=v.size()
		for i in 5:
			var f=i*.25
			for j in 41:
				var u=j/40.
				var a=TAU*u
				var p=axis(t).lerp(spike(t,u),.0001+f)
				p.x+=(1.-f)*(.074 if t<.5 else -.071)
				var normal=AXIS*signf(t-.5)+Vector3(.0,sin(a),cos(a))*.21
				add(p,normal,u,f,.32,.62+.31*f)
		grid(start,4,40)

func sweep(points:Array,radius:float,n_sides:int,keep:int):
	var start=v.size()
	var tangent=UP
	var distance=.0
	var total=points.size()-1
	for i in points.size():
		var t=float(i)/total
		var dir=(points[mini(i+1,total)]-points[maxi(0,i-1)]).normalized()
		if i==0 and absf(dir.dot(tangent))>.97:tangent=AXIS
		var side=dir.cross(tangent).normalized()
		tangent=side.cross(dir).normalized()
		if i>0:distance+=points[i].distance_to(points[i-1])
		for j in n_sides+1:
			var u=float(j)/n_sides
			var normal=tangent*sin(TAU*u)+side*cos(TAU*u)
			var p=points[i]+normal*radius*(1.06-t)
			add(p,normal,u*.41,distance,.05,.82-.26*t)
	grid(start,total,n_sides,keep)

func rootball(count:int):
	for i in count:
		var r=TAU*i/count+roll(-.21,.21)
		var radial=Vector3(.0,sin(r),cos(r))
		var root=axis(.04)
		var shoulder=root+radial*roll(.097,.216)-AXIS*roll(.09,.27)
		var tip=shoulder+radial*roll(.21,.39)-AXIS*roll(.09,.27)
		var toe=tip+radial*.07+Vector3(roll(-.27,.18),roll(-.21,.037),roll(-.13,.13))
		var line=[]
		for j in 9:line.append(root.bezier_interpolate(shoulder,tip,toe,j/8.))
		sweep(line,roll(.046,.118),8,3)
		for j in 3:
			var f=line[3+j]
			var q=line[4+j]+AXIS*roll(-.204,.16)+radial*roll(.073,.161)
			sweep([f,q,(toe+q)*.5+AXIS*roll(-.23,.28),q+radial*.24-AXIS*.318-Vector3.UP*.071],roll(.012,.028),6,2)

func stubs(count:int):
	for j in count:
		var t=(j+1.)/(count+1.)
		var u=roll(-.076,.247) if j%2==0 else roll(.21,.54)
		var end=spike(t,u)
		var outward=(end-axis(t)).normalized()
		var q=end+outward*roll(.06,.16)+AXIS*roll(.08,.19)
		sweep([axis(t),end+AXIS*.027,q,q+AXIS*.092,q+AXIS*.126+outward*.037],roll(.039,.088),8,3)

func fungus(t:float,side:float,w:float):
	# Thin ochre shelves with a rounded white rim and cream pores below.
	var start=v.size()
	var angle=roll(-.29,.69)
	var outward=Vector3(.0,sin(angle),side*cos(angle))
	var base=axis(t)+outward*limb(t)*.72
	for i in 9:
		var f=[.001,.38,.76,.931,1.,.942,.78,.44,.001][i]
		var h=[-.047,-.076,-.09,-.065,.0,.071,.101,.174,.186][i]
		for j in 13:
			var u=j/12.
			var a=(u-.5)*3.26
			var ray=Vector3(sin(a),.0,cos(a)*side)
			var edge=f*(1.+.067*sin(a*8.+t*17.))
			var p=base+w*(ray*edge+UP*(h+.038*edge*cos(7.*a)))
			var normal=ray*.31+UP*signf(i-4.)
			add(p,normal,u,f,.64,.84,i/8.)
	grid(start,8,12,2)
