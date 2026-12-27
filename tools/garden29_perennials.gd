extends SceneTree
# Cultivated plants use the same branch model with three growth habits.
# Each shoot, vein fold, sepal and seed is formed in local coordinates.
const DIR="res://assets/garden29/"
const Y=Vector3.UP
const GOLD=2.3999632297
var rng=RandomNumberGenerator.new()
var vertices=PackedVector3Array()
var colors=PackedColorArray()
var normals=PackedVector3Array()
var tex=PackedVector2Array()
var tiers=[]
var leafbase=Color("405a2b").srgb_to_linear()
var shoot=Color("92b443").srgb_to_linear()
var bark=Color("694931").srgb_to_linear()
var rows=0

func _initialize():
	rng.seed=817419
	clear()
	tea()
	save("camellia")
	clear()
	hydrangea()
	save("hydrangea")
	clear()
	sunflower()
	save("sunflower")
	quit()

func clear():
	vertices.clear()
	normals.clear()
	tex.clear()
	colors.clear()
	tiers=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]

func save(tag:String):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=tex
	arrays[Mesh.ARRAY_INDEX]=tiers[0]
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.0091:tiers[1],.029:tiers[2]})
	var status=ResourceSaver.save(mesh,DIR+tag+".res",ResourceSaver.FLAG_COMPRESS)
	print(tag," ",status," ",tiers.map(func(x):return x.size()/3)," ",mesh.get_aabb())

func roll(a:float,b:float)->float:return rng.randf_range(a,b)
func ray(a:float)->Vector3:return Vector3(cos(a),.0,sin(a))

func add(p:Vector3,n:Vector3,paint:Color,x:float,y:float,family:float):
	vertices.append(p)
	normals.append(n.normalized())
	tex.append(Vector2(x,y))
	colors.append(Color(paint.r,paint.g,paint.b,family))

func face(lod:int,a:int,b:int,c:int):
	tiers[lod].append(a)
	tiers[lod].append(b)
	tiers[lod].append(c)

func quad(lod:int,a:int,b:int,c:int,d:int):
	face(lod,a,b,c)
	face(lod,c,b,d)

func stem(a:Vector3,b:Vector3,ra:float,rb:float,tone:Color,sides:int,show:int):
	var axis=(b-a).normalized()
	var tangent=axis.cross(Vector3.RIGHT).normalized()
	var normal=axis.cross(tangent)
	var offset=vertices.size()
	for i in 2:
		for j in sides:
			var u=float(j)/sides
			var r=normal*sin(TAU*u)+tangent*cos(TAU*u)
			var p=a.lerp(b,float(i))+lerpf(ra,rb,i)*r
			add(p,r,tone,u,float(i),.041)
	for lod in show:
		var jump=2 if lod>0 and sides>=6 else 1
		for i in range(0,sides,jump):
			var j=(i+jump)%sides
			quad(lod,offset+i,offset+j,offset+sides+i,offset+sides+j)

func leaf(start:Vector3,dir:Vector3,up:Vector3,span:float,droop:float,paint:Color,petal:float,show:int):
	var along=dir.normalized()
	var side=along.cross(up).normalized()
	var face_normal=side.cross(along)
	var mark=vertices.size()
	var tilt=roll(-.24,.31)
	add(start,face_normal,paint*.49,.5,.0,petal)
	for k in 3:
		var t=[.23,.51,.79][k]
		var width=span*[.71,1.,.64][k]
		var axis=start+dir*t+face_normal*(.23*sin(t*PI)*span-droop*t*t)
		for j in [-1.,.0,1.]:
			var p=axis+side*(j*width)+face_normal*(width*(absf(j)*.231+j*tilt))
			var normal=face_normal-side*(j*.32+tilt)+along*droop*t*3.
			add(p,normal,paint*(.84+.13*t),.5+.5*j,t,petal)
	add(start+dir-face_normal*droop,face_normal+along*droop*4.,paint,.5,1.,petal)
	for j in 2:
		face(0,mark,mark+j+1,mark+j+2)
		quad(0,mark+j+1,mark+j+2,mark+j+4,mark+j+5)
		quad(0,mark+j+4,mark+j+5,mark+j+7,mark+j+8)
		face(0,mark+j+7,mark+j+8,mark+10)
	if show>1:
		face(1,mark,mark+1,mark+3)
		quad(1,mark+1,mark+3,mark+7,mark+9)
		face(1,mark+7,mark+9,mark+10)
	if show>2:
		face(2,mark,mark+4,mark+6)
		face(2,mark+4,mark+6,mark+10)

func tea():
	# A clipped dome over the older wood, with a lighter pair of leaves
	# at the growing tip of each branch.
	for i in 8:
		var d=ray(i*GOLD)
		var start=d*.073-Y*.14
		var knot=d*roll(.094,.171)+Y*roll(.27,.41)
		stem(start,knot,.023,.011,bark,6,3)
		for j in 6:
			var u=i*GOLD+roll(-.36,.47)
			var depth=roll(.057,.176) if j==0 else roll(.224,.551)
			var radial=ray(u)
			var high=.843-.631*depth*depth+roll(-.038,.044)
			var shoulder=radial*depth*.81+Y*high*.73
			var tip=radial*depth+Y*high
			stem(knot,shoulder,.009,.006,bark,4,2)
			stem(shoulder,tip,.006,.0026,leafbase,4,1)
			for k in 7:
				var t=(k+roll(.09,.85))/7.
				var p=shoulder.lerp(tip,t)
				var a=u+GOLD*k+roll(-.32,.32)
				var length=roll(.093,.159)*(1.26-.41*t)
				var axis=(ray(a)+Y*roll(.14,.79)).normalized()
				var growth=t*t*roll(.41,.93)
				var tone=leafbase.lerp(shoot,growth)*roll(.71,1.07)
				leaf(p,axis*length,Y,length*.267,.014,tone,.256,3 if k%2==0 else 2)
			for k in 2:
				var base=knot.lerp(shoulder,.39+.51*k)
				var direction=ray(u+roll(-.67,.53))
				var pose=direction*roll(.17,.293)+Y*.09
				leaf(base,pose,Y,.071,.071,leafbase*.79,.256,3)

func hydrangea():
	var blue=Color("879dcc").srgb_to_linear()
	var blush=Color("d892b5").srgb_to_linear()
	for i in 8:
		var a=GOLD*i
		var d=ray(a)
		var start=d*.1-Y*.146
		var shoulder=d*roll(.18,.26)+Y*roll(.349,.517)
		var end=d*(.056 if i==0 else roll(.279,.384))+Y*roll(.57,.87)
		stem(start,shoulder,.014,.008,bark,6,2)
		stem(shoulder,end,.008,.005,leafbase,4,2)
		for j in 8:
			var q=start.lerp(shoulder,.49+.162*j) if j<3 else shoulder.lerp(end,.17*(j-3))
			var axis=ray(a+j*2.134)*roll(.17,.274)+Y*roll(.039,.116)
			var color=leafbase.lerp(shoot,roll(.04,.26))
			leaf(q,axis,Y,.084,.084,color,.26,3)
		if i>4:continue
		var cylinder=roll(.156,.202)
		for k in 63:
			var f=(k+.17)/63.
			var lift=1.-1.19*f
			var radius=sqrt(1.-lift*lift)
			var normal=ray(k*GOLD)*radius+Y*lift
			var spray=end+normal*cylinder*roll(.891,1.07)
			var side=normal.cross(Vector3.RIGHT).normalized()
			var east=side.cross(normal).normalized()
			var shade=blue.lerp(blush,roll(.0,.43))*(.67+.26*lift)
			var mark=vertices.size()
			add(spray,normal,Color("f1ddad").srgb_to_linear(),.5,.5,.473)
			for j in 4:
				var angle=k*GOLD+j*PI*.5
				var v=(side*cos(angle)+east*sin(angle))*.048
				var wide=normal.cross(v)*.543
				var q=spray+v+normal*.006
				add(q-wide,normal+wide*6.,shade,.0,.81,.47)
				add(q+normal*.009,normal,shade*1.17,.5,1.,.47)
				add(q+wide,normal-wide*6.,shade,1.,.81,.47)
				var n=mark+1+3*j
				face(0,mark,n,n+1)
				face(0,mark,n+1,n+2)
				face(1,mark,n,n+2)
			quad(2,mark+1,mark+4,mark+10,mark+7)

func sunflower():
	var green=Color("688332").srgb_to_linear()
	var gold=Color("ffc02d").srgb_to_linear()
	var ochre=Color("ef861d").srgb_to_linear()
	var center=Vector3(.148,1.68,.157)
	var outward=Vector3(.21,.221,.93).normalized()
	var right=outward.cross(Y).normalized()
	var up=right.cross(outward)
	var knots=[Vector3.DOWN*.136,Vector3(.034,.63,.0),Vector3(.053,1.16,.029),Vector3(.13,1.561,.041),center]
	for i in 4:
		stem(knots[i],knots[i+1],.028-i*.004,.024-i*.004,green,8,3)
		for j in 3:
			var p=knots[i].lerp(knots[i+1],.49+.198*j)
			var turn=ray((i*3+j)*GOLD)
			var q=p+turn*.11+Y*.083
			stem(p,q,.009,.004,green,4,2)
			var length=roll(.198,.341)*(1.-.136*i)
			leaf(q,turn*length,Y,length*.43,length*.39,green*roll(.67,1.11),.26,3)
	var head=center+outward*.071
	stem(center-outward*.04,head,.054,.114,green,16,3)
	var start=vertices.size()
	var brown=Color("733b17").srgb_to_linear()
	for j in 5:
		var t=j*.25
		for i in 24:
			var a=i*TAU/24.
			var d=right*cos(a)+up*sin(a)
			var p=head+d*(.115*t)+outward*(1.-t*t)*.029
			add(p,outward+d*(.32*t),brown*(.67+.48*t),i/24.,t,.622)
	for lod in 3:
		var step=1<<lod
		for j in range(0,4,step):
			for i in range(0,24,step):
				var p=start+24*j+i
				var q=start+24*j+(i+step)%24
				quad(lod,p,q,p+24*step,q+24*step)
	for i in 36:
		var a=i*TAU/36.
		var side=right*cos(a)+up*sin(a)
		var p=head+side*.094-outward*.012
		var dir=side*roll(.093,.147)+outward*roll(.014,.067)
		leaf(p,dir,outward,.024,roll(.009,.071),gold.lerp(ochre,roll(.0,.37)),.81,3)
		if i%3==0:leaf(center,side*.154,outward,.031,.027,green,.26,2)
	for i in 142:
		var t=sqrt((i+.5)/142.)
		var d=right*cos(i*GOLD)+up*sin(i*GOLD)
		var p=head+d*(.108*t)+outward*(1.-t*t)*.029
		var paint=ochre if i%3==0 else brown
		stem(p,p+outward*.011,.0081,.0023,paint,4,1)