extends "res://tools/east29_crops_writer.gd"
const DEST="res://assets/east30_ibera/"
const ITEMS=["shale","kelp","drift","mussels"]

func _initialize():
	rng.seed=37519
	for i in 4:
		reset()
		match i:
			0:_shale()
			1:_kelp()
			2:_twig()
			3:_shells()
		surface(Vector3(.008,.024,.047))
		shape.resource_name=ITEMS[i]
		var path=DEST+ITEMS[i]
		var status=ResourceSaver.save(shape,path+"_staging.res",ResourceSaver.FLAG_COMPRESS)
		if status==OK:status=DirAccess.rename_absolute(path+"_staging.res",path+".res")
		if status!=OK:
			push_error("Cannot save "+path)
			quit(1)
			return
	quit()

func _chip(center:Vector3,size:Vector3,sides:int,tone:Color,levels:int):
	var offset=v.size()
	var shear=r(-.18,.18)
	var flat=r(.02,.17)
	for level in 4:
		for i in sides+1:
			var a=i*TAU/sides
			var d=around(a)
			var wobble=cos(3.*a+size.z*13.)*.09+sin(5.*a)*.14
			var axis=d*(1.+wobble)
			var width=[.71,1.,.817,.0][level]
			var rise=[-.47,.29,.78,1.04][level]
			var tint=tone*(.677+.146*level+.111*wobble)
			var nrm=(d*[1.,.896,.717,.0][level]+Y*[.04,.247,.79,1.][level]).normalized()
			var pos=axis*width+Y*(rise+width*(flat*d.z+shear*d.x))
			add(center+pos*size,nrm,Vector2(float(i)/sides,rise),tint,.071)
	grid(offset,3,sides,levels)

func _shale():
	_chip(Vector3.ZERO,Vector3(.481,.327,.309),9,c("b3987f"),4)
	for j in 6:
		var d=around(j*SPIN+.26)
		var size=r(.061,.147)
		var p=d*r(.417,.517)
		_chip(p,Vector3(size*1.01,size*r(.57,1.27),size*.73),5,c("a99072")*r(.79,1.261),1 if j%3 else 2)

func _kelp():
	for i in 7:
		var aim=around(r(-.812,.812))*(-1. if i%3==0 else 1.)
		var base=Vector3(r(-.246,.04),.021,r(-.094,.061))
		var reach=r(.236,.617)
		var across=aim.cross(Y)
		var tint=c("5d521d").lerp(c("282c0e"),r(.0,.871))
		var phase=r(.0,TAU)
		var offset=v.size()
		for j in 7:
			var t=j/6.
			var rise=.031+.026*sin(phase+t*10.)-.018*t
			var width=(.379+.61*sin(t*PI))*.037
			var twist=cos(phase+t*7.71)*.661
			var center=base+aim*(reach*t)+Y*rise+across*(.071*sin(phase+t*6.33))
			for s in [-1.,1.]:
				var p=center+across*width*s+Y*(width*twist*s)
				add(p,Y+across*twist,Vector2(.5+s*.5,t),tint*(.913+.24*t),.457)
		grid(offset,6,1,4 if i%3==1 else 2)
		if i%2==0:ball(base+Y*.027,Vector3(.017,.016,.011),c("847335"),.457,1,5,3)

func _twig():
	var wood=c("b59870")
	var a=Vector3(-.839,.049,.107)
	var b=Vector3(-.443,.083,-.031)
	var m=Vector3(.039,.064,.027)
	var q=Vector3(.584,.047,-.164)
	var tip=Vector3(.976,.046,-.137)
	pipe([a,b,m,q,tip],[.074,.086,.069,.044,.029],7,wood,.231,4,.896,.177)
	pipe([a,a-X*.027],[.073,.0],7,c("d1bc9d"),.279,2)
	pipe([tip,tip+X*.011],[.029,.0],7,c("bfac91"),.279,2)
	pipe([b,b+Vector3(-.239,.079,-.116),b+Vector3(-.316,.087,-.287)],[.047,.034,.011],5,wood*.78,.231,3)
	pipe([q,q+Vector3(.126,.049,.17),q+Vector3(.091,.071,.297)],[.026,.019,.007],4,wood*.93,.231,2)
	for i in 9:
		var d=around(SPIN*i)
		var p=a+d*r(.03,.069)
		var branch=(d-X*.47)*r(.037,.149)+Y*r(.0,.044)
		stem(p,p+branch,.011,.002,wood,.231,4,1)

func _shells():
	for i in 8:
		var d=around(i*SPIN)
		var side=d.cross(Y)
		var p=d*(.016+.014*i)+Y*.016
		var tip=p+d*r(.041,.086)+Y*r(.016,.047)
		var size=r(.016,.029)
		var tint=c("222334").lerp(c("433a51"),r(.041,.783))
		pipe([p,p.lerp(tip,.56),tip,tip+Y*.006],[.007,size,size*.713,.0],6,tint,.721,2 if i%3 else 4,.684,.031)
		lamina(p,tip,side*.004,c("af9985"),.831,1,.016)
	for i in 7:
		var p=around(i*SPIN)*r(.074,.157)
		pipe([p-Y*.013,p+Y*.017,p+Y*.027],[.018,.014,.008],5,c("ddd0b7"),.848,1,.97,.23)
