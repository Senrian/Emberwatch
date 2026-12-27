extends SceneTree

# Ice survey for Mirror Bay. The survey uses the same coordinates as
# landscape.gd. Bake again if tools/highroad.py changes the lake basin.
# godot --headless --script res://tools/garden29_lake.gd
const ANCHOR=Vector2(632.,-2832.)
const WIDTH=1537
const LOW=219.8
const FLAT=219.838
const SHORE=512
const AXES=Vector2(1.84,1.)
var dice=RandomNumberGenerator.new()
var survey:PackedFloat32Array
var banks=PackedFloat32Array()
var cliff=PackedFloat32Array()
var verts=PackedVector3Array()
var normals=PackedVector3Array()
var paint=PackedColorArray()
var params=PackedVector2Array()
var indices=PackedInt32Array()
var sheet=ArrayMesh.new()
var fissures=0

func _initialize():
	var raw=FileAccess.open("res://assets/highroad/rim.land",FileAccess.READ)
	if not raw:
		push_error("Bake the highroad terrain before the bay.")
		quit(1)
		return
	dice.seed=173299
	survey=raw.get_buffer(WIDTH*256*4).to_float32_array()
	map_bank()
	pane()
	finish("Black ice")
	network()
	finish("Pressure seams")
	float_ice()
	finish("Shore ice")
	var err=ResourceSaver.save(sheet,"res://assets/garden29/mirror_bay.res",ResourceSaver.FLAG_COMPRESS)
	print("Bay survey ",sheet.get_aabb()," segments ",fissures," status ",err)
	quit(err)

func roll(a:float,b:float)->float:return dice.randf_range(a,b)

func elevation(p:Vector2)->float:
	var q=(ANCHOR+p+Vector2.ONE*3072.)*.25
	var index=floori(q.y)*WIDTH+floori(q.x)
	var d=q-q.floor()
	var a=survey[index+1]
	var b=survey[index+WIDTH]
	if d.x+d.y<=1.:
		return survey[index]*(1.-d.x-d.y)+a*d.x+b*d.y
	return survey[index+WIDTH+1]*(d.x+d.y-1.)+a*(1.-d.y)+b*(1.-d.x)

func map_bank():
	for i in SHORE:
		var t=i*TAU/SHORE
		var axis=Vector2.from_angle(t)*AXES
		var r=128.+1.96*sin(t*11.)+.98*sin(t*23.+.78)+.61*cos(t*39.)
		while r>60. and elevation(axis*r)>LOW+.021:r-=.38
		cliff.append(r)
	for i in SHORE:
		var k=.0
		for j in range(-3,4):k+=cliff[posmod(i+j,SHORE)]*(4.-absf(j))/16.
		banks.append(minf(k,cliff[i]+1.18))

func fringe(q:Vector2)->float:
	var p=q/AXES
	var a=posmod(floori(p.angle()*SHORE/TAU),SHORE)
	return banks[a]-p.length()

func vec(p:Vector2,h:float=.0)->Vector3:return Vector3(p.x,h,p.y)

func add(p:Vector3,n:Vector3,c:Color,uv:Vector2)->int:
	verts.append(p)
	normals.append(n)
	paint.append(c)
	params.append(uv)
	return verts.size()-1

func face(a:int,b:int,c:int):
	indices.append(a)
	indices.append(b)
	indices.append(c)

func finish(label:String):
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=params
	data[Mesh.ARRAY_COLOR]=paint
	data[Mesh.ARRAY_INDEX]=indices
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	sheet.surface_set_name(sheet.get_surface_count()-1,label)
	print(label," ",verts.size()," vertices ",int(indices.size()/3)," faces")
	verts.clear()
	normals.clear()
	params.clear()
	paint.clear()
	indices.clear()

func pane():
	var mid=add(Vector3.ZERO,Vector3.UP,Color.WHITE,Vector2(90.,0.))
	var distances=[39.,14.,8.,4.,2.,.0]
	for i in SHORE:
		var axis=Vector2.from_angle(i*TAU/SHORE)*AXES
		for d in distances:
			var r=banks[i]-d
			var drop=maxf(.0,.027*(1.-d*.51))
			var point=vec(axis*r,-drop)
			add(point,Vector3.UP,Color.WHITE,Vector2(d,r))
	for i in SHORE:
		var a=1+i*distances.size()
		var b=1+((i+1)%SHORE)*distances.size()
		face(mid,a,b)
		for j in distances.size()-1:
			face(a+j,b+j+1,b+j)
			face(a+j,a+j+1,b+j+1)

func network():
	# Long intersecting splits across the prevailing wind, with isolated
	# impacts and secondary branches. A shallow approach near the landing.
	for i in 16:
		var a=Vector2(roll(-182.,161.),roll(-73.,74.))
		if i<6:a=Vector2((i-2.5)*51.,roll(-25.,23.))
		if i==0:a=Vector2(-.71,81.)
		if i==1:a=Vector2(-14.,103.)
		if fringe(a)<5.:continue
		var direction=roll(-.77,.77) if i%2==0 else roll(.94,2.17)
		rift(a,direction,roll(42.,126.),2)
		rift(a,direction+PI+roll(-.23,.23),roll(34.,142.),2)
		if i<4:rift(a,direction+.91,roll(12.,28.),1)
	for i in 34:
		var point=Vector2(roll(-212.,212.),roll(-112.,112.))
		if fringe(point)<6.:continue
		var count=dice.randi_range(2,6)
		for j in count:
			rift(point,j*TAU/count+roll(-.16,.16),roll(.85,4.95),0)

func rift(anchor:Vector2,angle:float,extent:float,strength:int):
	var p=anchor
	var theta=angle
	var previous=0
	var seed=roll(.07,.98)
	var size=[.081,.219,.447][strength]*roll(.67,1.382)
	var distance=.0
	var next=roll(.61,4.3) if strength==1 else roll(3.4,12.)
	var direction=Vector2.from_angle(angle)
	while distance<=extent:
		if fringe(p)<2.6 or elevation(p)>LOW+.022:break
		var r=size*minf(1.,(1.-distance/extent)*4.4+.29)*roll(.83,1.12)
		var info=Color(strength*.5,seed,minf(1.,(extent-distance)*1.26),1.)
		var spread=Vector2(-direction.y,direction.x)*r
		var bias=.003+strength*.001
		var left=add(vec(p-spread,bias),Vector3.UP,info,Vector2(-1.,distance))
		var right=add(vec(p+spread,bias),Vector3.UP,info,Vector2(1.,distance))
		if distance>.0:
			face(previous,left,right)
			face(previous,right,previous+1)
			fissures+=1
		previous=left
		var step_size=roll(.46,1.39) if strength==2 else roll(.19,.66)
		if distance>=next and strength>0:
			var turn=signf(roll(-1.,1.))*roll(.33,1.27)
			rift(p,theta+turn,roll(2.6,16.4) if strength==2 else roll(.51,3.53),strength-1)
			next+=roll(4.3,11.2)
		theta+=roll(-.11,.11)
		theta=lerpf(theta,angle,.031)
		if dice.randf()<.078:theta+=roll(-.27,.27)
		direction=Vector2.from_angle(theta)
		p+=direction*step_size
		distance+=step_size

func float_ice():
	# Folded plates, their torn edges and the thin chips underneath.
	# Keep the open walk down from the previous meridian unimpeded.
	for i in 42:
		var t=TAU*i/42.+roll(-.026,.026)
		if absf(t-PI*.5)<.087:continue
		var bed=Vector2.from_angle(t)*AXES
		var normal=(bed/AXES/AXES).normalized()
		var along=normal.orthogonal()
		var bank=bed*(banks[roundi(t*SHORE/TAU)%SHORE]-roll(1.27,4.98))
		var size=roll(.41,1.31)
		var run=roll(1.,8.)*size
		for j in dice.randi_range(20,52):
			var where=bank+normal*roll(-1.67,1.67)*size+along*roll(-run,run)
			var h=elevation(where)-FLAT
			if absf(h)>.51:continue
			var r=size*roll(.291,1.54)
			if j%3!=1:r*=.412
			slab(where,maxf(-.045,h),along.angle()+roll(-.96,.96),r)

func slab(p:Vector2,y:float,yaw:float,width:float):
	var long=Vector2.from_angle(yaw)
	var side=long.orthogonal()
	var depth=roll(.37,.81)*width
	var incline=roll(-.19,.31)
	var roll_angle=roll(-.41,.45)
	var count=dice.randi_range(4,8)
	var c=Color(roll(.19,.86),roll(.33,1.),roll(.14,.97),1.)
	var up=Vector3.UP-vec(long)*incline-vec(side)*roll_angle
	var base=vec(p,y+width*.133)
	var top=add(base,up.normalized(),c,Vector2(1.,.68))
	var corners=[]
	for i in count:
		var t=(i+roll(-.22,.22))*TAU/count
		var x=width*cos(t)*roll(.72,1.09)
		var z=depth*sin(t)*roll(.83,1.07)
		var edge=base+vec(long*x+side*z,incline*x+roll_angle*z+roll(-.018,.011))
		corners.append(edge)
		add(edge,up.normalized(),c,Vector2(1.,.06))
	for i in count:
		var j=(i+1)%count
		face(top,top+1+i,top+1+j)
		var a=corners[i]
		var b=corners[j]
		var n=(a-b).cross(Vector3.UP).normalized()
		var q=add(a,n,c,Vector2(.0,.94))
		add(b,n,c,Vector2(.0,.94))
		var floor=y-.139*width-.041
		add(Vector3(b.x,floor,b.z),n,c,Vector2(.0,.0))
		add(Vector3(a.x,floor,a.z),n,c,Vector2(.0,.0))
		face(q,q+1,q+2)
		face(q,q+2,q+3)
