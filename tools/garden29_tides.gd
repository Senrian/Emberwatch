extends SceneTree
# The intertidal scallop shell, paired pearl valves and black mussels
# use the same growth rules but have distinct hinges and radial sculpture.
const DIR="res://assets/garden29/"
var rng=RandomNumberGenerator.new()
var v=PackedVector3Array()
var n=PackedVector3Array()
var uv=PackedVector2Array()
var ink=PackedColorArray()
var indices=[]
var turbulence=FastNoiseLite.new()
const UP=Vector3.UP

func _initialize():
	rng.seed=897321
	turbulence.seed=87293
	turbulence.frequency=.47
	turbulence.fractal_octaves=4
	next()
	valve(.083,.157,1.,.083,.17)
	save("scallop")
	next()
	oyster(false)
	oyster(true)
	save("mother")
	next()
	orb(Vector3.ZERO,.017)
	save("pearl")
	next()
	for i in 3:
		valve(.026,.098,1.,.113,.88,Vector3((i-1)*.057,.0,rand(-.043,.036)))
	save("mussels")
	for j in 2:
		next()
		group(j)
		save("fissure"+str(j),true)
	quit()

func rand(a:float,b:float)->float:return rng.randf_range(a,b)
func next():
	v.clear()
	n.clear()
	uv.clear()
	ink.clear()
	indices=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]

func vertex(p:Vector3,normal:Vector3,u:float,t:float,c:Color):
	v.append(p)
	n.append(normal.normalized())
	uv.append(Vector2(u,t))
	ink.append(c)

func grid(start:int,rows:int,cols:int):
	for lod in 3:
		var step=1<<lod
		for i in range(0,rows,step):
			for j in range(0,cols,step):
				var a=start+i*(cols+1)+j
				var b=a+mini(cols-j,step)
				var jump=mini(rows-i,step)*(cols+1)
				for k in [a,b,a+jump,b,b+jump,a+jump]:indices[lod].append(k)

func save(name:String,large:bool=false):
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=n
	data[Mesh.ARRAY_COLOR]=ink
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=indices[0]
	var mesh=ArrayMesh.new()
	var lod={.066:indices[1],.176:indices[2]} if large else {.0033:indices[1],.008:indices[2]}
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lod)
	var status=ResourceSaver.save(mesh,DIR+name+".res",ResourceSaver.FLAG_COMPRESS)
	print(name," ",status," ",indices.map(func(x):return x.size()/3)," ",mesh.get_aabb())
	if large:
		# Down-sample the walkable ledges too. Keep all angular corners.
		var shape=ConcavePolygonShape3D.new()
		var faces=PackedVector3Array()
		for j in indices[1]:faces.append(v[j])
		shape.backface_collision=true
		shape.set_faces(faces)
		ResourceSaver.save(shape,DIR+name+"_body.res",ResourceSaver.FLAG_COMPRESS)

func valve(width:float,length:float,direction:float,hinge:float,kind:float,pivot:Vector3=Vector3.ZERO):
	var first=v.size()
	var columns=32
	var rows=12
	for row in rows+1:
		var t=float(row)/rows
		var radius=.071+.929*t
		for column in columns+1:
			var u=float(column)/columns
			var a=(2.*u-1.)*1.33
			var ridges=cos(14.*a*PI)
			var scallop=.9+.1*cos(2.*a)+.016*ridges
			var distance=radius*length*scallop
			var x=sin(a)*width*radius
			var z=distance*(.33+.67*cos(a))
			var vault=(.089+sin(t*PI))*(.11+.89*cos(a))
			var fold=.051*ridges*t
			var y=(vault*.36+fold)*width*direction
			var p=Vector3(x,y,z).rotated(Vector3.RIGHT,-hinge)-Vector3.BACK*length*.5
			p.y+=.045 if kind>.37 and kind<.7 else -.002
			var normal=Vector3(.63*sin(a),1.,.94*(t-.62)+fold*4.).normalized()
			normal=normal.rotated(Vector3.RIGHT,-hinge)
			var colour=Color(kind,.59+.27*ridges,clampf(vault,.0,1.),1.)
			vertex(p+pivot,normal,u,t,colour)
	grid(first,rows,columns)

func orb(origin:Vector3,r:float):
	var first=v.size()
	for i in 9:
		var b=i*PI/8.
		for j in 13:
			var a=TAU*j/12.
			var dir=Vector3(cos(a)*sin(b),cos(b),sin(a)*sin(b))
			vertex(origin+dir*r,dir,j/12.,i/8.,Color(1.,.81,.68,1.))
	grid(first,8,12)

func group(kind:int):
	# Fractured lava descending into the sea. Angular veins join the
	# top of each column to a common bed several metres below sea level.
	for iz in range(-3,4):
		for ix in range(-6,7):
			var q=Vector2(ix*1.48+posmod(iz,2)*.74,iz*1.27)
			var extent=Vector2(q.x/10.,q.y/4.61).length()
			if extent>1.+rand(-.079,.079):continue
			var broken=turbulence.get_noise_2d(q.x+kind*32.,q.y*.75)
			var tide=sin(q.x*.47+q.y*.62+kind*3.)*1.21
			var h=maxf(.29,2.33+broken*2.41+tide+2.34*(1.-extent))
			pillar(q,h)

func pillar(center:Vector2,height:float):
	var first=v.size()
	var tilt=Vector2(rand(.03,.13),rand(-.12,-.027))
	var phase=rand(-.064,.064)+PI/6.
	var radii=[]
	for i in 6:radii.append(rand(.74,.968))
	var axis=Vector2(rand(-.26,.21),rand(-.23,.23))
	for i in 13:
		var t=[-5.47,-2.71,-1.23,-.238,height*.19,height*.347,height*.549,height*.614,height*.806,height-.17,height-.053,height,height+.031][i]
		var core=center+tilt*t
		var radius=[1.14,1.13,1.11,1.06,1.04,1.,1.02,1.01,1.,.994,.936,.829,.01][i]
		for j in 13:
			var first_id=(j/2)%6
			var start=Vector2.from_angle(phase+first_id*PI/3.)*radii[first_id]
			var end=Vector2.from_angle(phase+(first_id+1)*PI/3.)*radii[(first_id+1)%6]
			var p=start.lerp(end,.5) if j%2 else start
			var r=.031*turbulence.get_noise_3d(core.x*2.+p.x,t*5.14,core.y+p.y*2.)
			var plane=t+axis.dot(p)*radius+.089*r
			var offset=core+p*(radius+r)
			var up=Vector3(p.x,-tilt.dot(p),p.y)
			if i>=10:up=up.lerp(Vector3(-axis.x,1.,-axis.y),(i-9)/3.)
			var face=Color(.51+axis.x,.62+axis.y,clampf((i-8.)*.25,.0,1.),1.)
			vertex(Vector3(offset.x,plane,offset.y),up,j/12.,t,face)
	grid(first,12,12)

# Two matching, irregular valves meet around the same commissure. The
# concave lining rolls over the scalloped lip into a calcified exterior.
func oyster(upper:bool):
	var first=v.size()
	var rows=20
	var cols=80
	var sign_y=1. if upper else -1.
	var pivot=Vector3(.0,.035,-.081)
	var height=.019 if upper else .027
	var tilt=-1.06 if upper else .0
	for j in rows*2+1:
		var t=1.-absf(1.-float(j)/rows)
		var lip=sin((float(j)/rows-1.)*PI*.5)
		var thick=smoothstep(-.13,.13,lip)
		for i in cols+1:
			var u=float(i)/cols
			var a=u*TAU
			var grooves=cos(23.*a+.53*sin(a*7.)+1.34*sin(4.*a+t*2.))
			var fluting=sin(6.*a-.57*sin(3.*a)+.46*t)
			var irregular=1.+(.071*sin(a*3.)+.038*cos(7.*a)+.046*fluting+.021*grooves)*t
			var r=maxf(.0002,t)*irregular*(1.+.012*thick)
			var x=sin(a)*.089*r*(1.+.192*cos(a))
			var z=.084+cos(a)*.091*r
			var chamber=pow(maxf(.0,1.-t*t),.91)
			var serration=t*t*(.0048*fluting+.00122*grooves+.002*absf(sin(a*3.)))
			var bowl=sign_y*(height*chamber+thick*(.0043+.0014*grooves))
			var p=Vector3(x,bowl+serration,z)
			var normal=Vector3(sin(a)*t*.64,sign_y,cos(a)*.68*t)
			normal=normal.lerp(Vector3(sin(a),sign_y*.13,cos(a)),smoothstep(.87,1.,t))
			var colour=Color(.64 if upper else .41,.48+.239*grooves+.18*fluting,1.-thick,1.)
			vertex(pivot+p.rotated(Vector3.RIGHT,tilt),normal.rotated(Vector3.RIGHT,tilt),u,t,colour)
	grid(first,rows*2,cols)
