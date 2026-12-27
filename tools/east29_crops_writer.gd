extends SceneTree
# Offline strip and twig writer for the regional flora. Arrays contain
# real two-sided leaves; rings at the base of each stem lie below grade.
const DIR="res://assets/east29_fields/"
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SPIN=2.3999632297
const PI2=TAU
var rng=RandomNumberGenerator.new()
var v=PackedVector3Array()
var n=PackedVector3Array()
var tex=PackedVector2Array()
var ink=PackedColorArray()
var lods=[]
var shape=ArrayMesh.new()
var pieces=0
var mass=.0

func reset():
	shape=ArrayMesh.new()
	pieces=0
	clear()

func clear():
	v.clear()
	n.clear()
	tex.clear()
	ink.clear()
	lods=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]

func r(a:float,b:float)->float:return rng.randf_range(a,b)
func c(rgb:String)->Color:return Color(rgb).srgb_to_linear()
func around(a:float)->Vector3:return Vector3(cos(a),.0,sin(a))

func add(point:Vector3,normal:Vector3,uv:Vector2,paint:Color,kind:float):
	v.append(point)
	n.append(normal.normalized())
	tex.append(uv)
	ink.append(Color(paint.r,paint.g,paint.b,kind))

func triangle(lod:int,a:int,b:int,d:int):
	lods[lod].append(a)
	lods[lod].append(b)
	lods[lod].append(d)

func panel(lod:int,a:int,b:int,d:int,e:int):
	triangle(lod,a,b,d)
	triangle(lod,d,b,e)

func grid(offset:int,rows:int,sides:int,last:int=4):
	for lod in last:
		var step=1<<lod
		var stride=mini(step,maxi(1,sides/4))
		for j in range(0,rows,step):
			for i in range(0,sides,stride):
				var a=offset+j*(sides+1)+i
				var b=a+mini(stride,sides-i)
				var shift=mini(step,rows-j)*(sides+1)
				panel(lod,a,b,a+shift,b+shift)

func pipe(path:Array,width:Array,sides:int,tone:Color,kind:float=.037,last:int=4,ratio:float=1.,knot:float=.0):
	var offset=v.size()
	var along=Z
	var distance=.0
	for j in path.size():
		var p=path[j]
		var tangent=(path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		if absf(tangent.dot(along))>.937:along=X if absf(tangent.dot(X))<.82 else Y
		var side=tangent.cross(along).normalized()
		along=side.cross(tangent).normalized()
		if j:distance+=p.distance_to(path[j-1])
		for i in sides+1:
			var u=float(i)/sides
			var a=u*TAU
			var axis=along*cos(a)+side*sin(a)*ratio
			var normal=along*cos(a)+side*sin(a)/ratio
			var swell=1.+knot*(.61*sin(a*5.+distance*.39)+.37*cos(9.*a-distance*.17))
			var q=p+axis*width[j]*swell
			var tint=tone*(.91+.073*sin(a*7.+distance*.83))
			add(q,normal,Vector2(u,distance),tint,kind)
	grid(offset,path.size()-1,sides,last)

func stem(a:Vector3,b:Vector3,low:float,high:float,tint:Color,kind:float=.037,sides:int=6,last:int=4):
	pipe([a,b],[low,high],sides,tint,kind,last)

func ball(center:Vector3,size:Vector3,paint:Color,kind:float=.761,last:int=3,sides:int=8,bands:int=6,groove:float=.0):
	var offset=v.size()
	for i in bands+1:
		var t=float(i)/bands
		var u=PI*t
		for j in sides+1:
			var yaw=TAU*j/sides
			var axis=around(yaw)*sin(u)
			var p=axis*(1.+groove*cos(7.*yaw))+Y*cos(u)
			var normal=(p/size).normalized()
			add(center+p*size,normal,Vector2(float(j)/sides,t),paint*(1.077-.383*t),kind)
	grid(offset,bands,sides,last)

func leaf(root:Vector3,dir:Vector3,up:Vector3,width:float,droop:float,tone:Color,kind:float=.442,last:int=3,rise:float=.0):
	var axis=dir.normalized()
	var side=axis.cross(up).normalized()
	if side.is_zero_approx():side=axis.cross(X).normalized()
	var normal=side.cross(axis).normalized()
	var first=v.size()
	var bend=r(-.19,.21)
	add(root,normal,Vector2(.5,.0),tone*.59,kind)
	for i in 3:
		var t=[.22,.51,.79][i]
		var w=width*[.74,1.,.61][i]
		var q=root+dir*t+normal*((rise+.23*width)*sin(PI*t)-droop*t*t)
		for j in [-1.,.0,1.]:
			var p=q+side*j*w+normal*(absf(j)*w*.232+j*w*bend)
			var surface=normal-side*(.41*j+bend)+axis*droop*t*1.63
			add(p,surface,Vector2(.5+.5*j,t),tone*(.71+.27*t+.033*j),kind)
	add(root+dir-normal*droop,normal+axis*droop*2.,Vector2(.5,1.),tone,kind)
	for j in 2:
		triangle(0,first,first+j+1,first+j+2)
		panel(0,first+j+1,first+j+2,first+j+4,first+j+5)
		panel(0,first+j+4,first+j+5,first+j+7,first+j+8)
		triangle(0,first+j+7,first+j+8,first+10)
	if last>=2:
		triangle(1,first,first+1,first+3)
		panel(1,first+1,first+3,first+7,first+9)
		triangle(1,first+7,first+9,first+10)
	if last>=3:
		triangle(2,first,first+4,first+6)
		triangle(2,first+4,first+6,first+10)
	if last>=4:
		triangle(3,first+4,first+6,first+10)

func lamina(root:Vector3,end:Vector3,width:Vector3,tone:Color,kind:float=.454,last:int=4,fall:float=.0):
	var normal=width.cross(end-root).normalized()
	var mid=root.lerp(end,.56)+Y*fall
	var start=v.size()
	add(root,normal,Vector2(.5,.0),tone*.61,kind)
	add(mid-width,normal,Vector2(.0,.53),tone*.87,kind)
	add(mid+width,normal,Vector2(1.,.53),tone*.93,kind)
	add(end,normal+Y*.291,Vector2(.5,1.),tone,kind)
	for lod in last:
		if lod<3:triangle(lod,start,start+1,start+2)
		triangle(lod,start+1,start+2,start+3)

func surface(cuts:Vector3):
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=ink
	a[Mesh.ARRAY_TEX_UV]=tex
	a[Mesh.ARRAY_INDEX]=lods[0]
	var levels={}
	var amount=lods[0].size()
	for i in 3:
		if lods[i+1].size()>2 and lods[i+1].size()<amount:
			levels[cuts[i]]=lods[i+1]
			amount=lods[i+1].size()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],levels)
	pieces+=1
	mass+=v.size()*32.
	for tier in lods:mass+=tier.size()*2.
	print("  ",v.size()," vertices, ",lods.map(func(a):return a.size()/3)," faces")

func save(tag:String,cuts=Vector3(.017,.049,.114)):
	if v.size():surface(cuts)
	shape.resource_name=tag
	var status=ResourceSaver.save(shape,DIR+tag+".res",ResourceSaver.FLAG_COMPRESS)
	print(tag," ",status," AABB=",shape.get_aabb())
