extends SceneTree
# Two trees drawn from separate growth histories. Side branches originate
# inside the bole and the flared roots fork again where they meet soil.
const UID="res://assets/garden29/redwood"
const UP=Vector3.UP
const GOLDEN_ANGLE=2.3999632297
var rng=RandomNumberGenerator.new()
var shape=ArrayMesh.new()
var v=PackedVector3Array()
var n=PackedVector3Array()
var uv=PackedVector2Array()
var colors=PackedColorArray()
var bands=[]
var phase=.0
var crown=.0

func _initialize():
	for index in 2:
		rng.seed=472381+index*13891
		shape=ArrayMesh.new()
		phase=rand(.0,TAU)
		crown=52.2+index*5.28
		clear()
		bole()
		for i in 12:
			var a=GOLDEN_ANGLE*i+rand(-.131,.131)
			shank(a,rand(3.21,5.91),rand(.38,.83))
		var limbs=[]
		for i in 94:
			var live=i>14
			var h=rand(4.2,17.) if not live else lerpf(14.2,crown-1.,(i-15+rand(-.47,.37))/79.)
			var a=phase+GOLDEN_ANGLE*i+rand(-.29,.29)
			var axis=ray(a)
			var t=h/crown
			var reach=rand(6.1,10.26)*pow(maxf(.06,1.-t),.56) if live else rand(.42,2.67)
			var thickness=(1.-t)*rand(.21,.36)+.062
			var branch=[]
			var radii=[]
			var start=center(h)+axis*width(h)*.72
			var climb=rand(-.068,.27)
			for j in 6:
				var u=float(j)/5.
				var bend=-.13*sin(u*PI)+climb*u+.27*u*u
				var twist=sin(u*PI)*rand(-.124,.13)
				var p=start+(axis*u+axis.cross(UP)*twist+UP*bend)*reach
				branch.append(p)
				radii.append(thickness*lerpf(1.,.161,u))
			tube(branch,radii,5,[1,2,0])
			if live:limbs.append([branch,axis,t])
		if save()<0:return
		clear()
		for limb in limbs:needles(limb[0],limb[1],limb[2])
		if save()<0:return
		var err=ResourceSaver.save(shape,UID+str(index)+".res",ResourceSaver.FLAG_COMPRESS)
		print("redwood ",index," ",err," ",shape.get_aabb())
	quit()

func rand(a:float,b:float)->float:return rng.randf_range(a,b)
func ray(a:float)->Vector3:return Vector3(cos(a),.0,sin(a))

func clear():
	v.clear()
	n.clear()
	uv.clear()
	colors.clear()
	bands=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]

func add(p:Vector3,normal:Vector3,u:float,h:float,c:Color):
	v.append(p)
	n.append(normal.normalized())
	uv.append(Vector2(u,h))
	colors.append(c)

func quad(a:int,b:int,c:int,d:int,mode:int):
	for k in [a,b,c,b,d,c]:bands[mode].append(k)

func save()->int:
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_NORMAL]=n
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_INDEX]=bands[0]
	print("Redwood vertices ",v.size()," faces ",bands.map(func(p):return int(p.size()/3)))
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{.017:bands[1],.053:bands[2]})
	return 0

func center(y:float)->Vector3:
	var age=maxf(.0,y/crown)
	return Vector3((.71*sin(.23*y+phase)-1.14)*age,y,(.63*cos(.18*y+phase)+.37)*age)

func width(y:float)->float:
	var t=maxf(.0,y/crown)
	return .119+1.322*pow(maxf(.0,1.-t),.669)+.86*exp(-maxf(.0,y)*.743)

func bole():
	var num=48
	var sides=40
	for j in num+1:
		var t=pow(float(j)/num,1.871)
		var y=lerpf(-1.027,crown,t)
		var origin=center(y)
		var r=width(y)
		for i in sides+1:
			var f=float(i)/sides
			var a=TAU*f+phase
			var irregular=.093*sin(a*9.+y*.163)+.043*sin(4.*a-y*.137)+.031*cos(a*14.-.33*y)
			var column=pow(.5+.5*cos(a*8.+.39*sin(y)),1.66)
			var foot=column*exp(-maxf(y,.0)*.54)
			var bulge=1.+irregular+foot*.367
			var d=ray(a)
			var normal=(d+UP*(.023+.47*foot)+d.cross(UP)*sin(a*9.+y*.163)*.416).normalized()
			var shade=.71+.163*cos(y*.28+a*4.)+irregular
			add(origin+d*r*bulge,normal,6.*f,y*.19,Color(shade,column,1.,1.))
	for lod in 3:
		var stride=1<<lod
		for j in range(0,num,stride):
			for i in range(0,sides,stride):
				var q=j*(sides+1)+i
				quad(q,q+stride,q+stride*(sides+1),q+stride*(sides+2),lod)

func tube(points:Array,radii:Array,count:int,steps:Array):
	var offset=v.size()
	var distance=.0
	for j in points.size():
		var p=points[j]
		if j>0:distance+=p.distance_to(points[j-1])
		var tangent=(points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]).normalized()
		var normal=tangent.cross(UP).normalized()
		var other=tangent.cross(normal)
		for i in count+1:
			var f=float(i)/count
			var a=TAU*f
			var d=normal*cos(a)+other*sin(a)
			var r=radii[j]*(1.+.12*cos(a*3.+distance*.73))
			add(p+d*r,d,.937*f,distance*.314,Color(.76,.35,.0,1.))
	for lod in 3:
		if steps[lod]<1:continue
		var stride=steps[lod]
		for j in range(0,points.size()-1,stride):
			var jump=mini(stride,points.size()-1-j)*(count+1)
			for i in count:
				var q=offset+j*(count+1)+i
				quad(q,q+1,q+jump,q+jump+1,lod)

func shank(angle:float,length:float,r:float):
	var dir=ray(angle)
	var spread=rand(-.27,.19)
	var out=[]
	var radii=[]
	for j in 7:
		var t=j/6.
		var rise=2.31*pow(1.-t,4.)-.13-.73*pow(t,6.)
		var q=dir*(1.37+(length-1.17)*t)+dir.cross(UP)*sin(t*PI)*spread*length
		q.y=rise
		out.append(q)
		radii.append(r*(1.-.91*t))
	tube(out,radii,8,[1,2,3])
	for j in [2,3]:
		var d=ray(angle+signf(j-2.5)*.59)
		var p=out[j]
		var middle=p+d*rand(.62,.864)
		middle.y=.018
		tube([p,middle,middle+d*1.37-UP*.61],[.26,.186,.04],5,[1,2,0])

func needles(branch:Array,axis:Vector3,age:float):
	var tint=rand(.53,.934)
	for j in range(2,6):
		var p=branch[j]
		var side=axis.cross(UP)
		var angle=rand(-PI,PI)
		for k in 5:
			var d=ray(angle+j*.749+GOLDEN_ANGLE*k)
			var dir=(d*.73+axis*rand(.17,.729)+UP*rand(-.56,.94)).normalized()
			var broad=dir.cross(UP+side*.46).normalized()
			var length=rand(1.56,2.97)*lerpf(1.12,.85,age)
			var tall=dir*length
			var across=broad*rand(.84,1.324)
			var o=p-dir*.441
			var front=broad.cross(dir)
			if front.y<.0:front=-front
			var shade=clampf(tint+rand(-.163,.182),.27,.981)
			var ix=v.size()
			var a=Color(shade*.81,age,.0,1.)
			var b=Color(shade,age,.0,1.)
			add(o-across,front-broad*.27,.0,1.,a)
			add(o-across+tall,front-broad*.23+UP*.18,.0,.0,b)
			add(o+across,front+broad*.27,1.,1.,a)
			add(o+across+tall,front+broad*.27+UP*.09,1.,.0,b)
			quad(ix,ix+1,ix+2,ix+3,0)
			if k%3!=2:quad(ix,ix+1,ix+2,ix+3,1)
			if k%3==0:quad(ix,ix+1,ix+2,ix+3,2)
