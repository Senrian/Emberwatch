extends RefCounted
# Small reusable meshes, built once per world. All blades have real thickness
# in silhouette and bend at their root. UV.y carries the length up each blade.
var rng=RandomNumberGenerator.new()
var tool:SurfaceTool

func _init():
	rng.seed=118592

func _start():
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func _mesh():
	tool.index()
	var result=tool.commit()
	tool=null
	return result

func _v(p:Vector3,n:Vector3,col:Color,u:float,v:float):
	tool.set_normal(n)
	tool.set_color(col)
	tool.set_uv(Vector2(u,v))
	tool.add_vertex(p)

func _r(lo:float,hi:float)->float:
	return rng.randf_range(lo,hi)

func _unit()->Vector3:
	var a=rng.randf()*TAU
	return Vector3(cos(a),0,sin(a))

func _strip(origin:Vector3,dir:Vector3,h:float,spread:float,width:float,bend:float,c:Color,steps:int):
	var up=Vector3.UP
	var side=up.cross(dir)
	var twist=_r(-.82,.82)
	var k=_r(.1,.67)
	var droop=spread*bend
	var prev_l:Vector3
	var prev_r:Vector3
	var prev_n:Vector3
	for i in steps+1:
		var t=float(i)/steps
		var end=origin+up*h*(t-droop*t*t*t)+dir*spread*(k*t+(1.-k)*t*t)
		var lateral=side.rotated(up,twist*t)
		var vel=up*h*(1.-3.*droop*t*t)+dir*spread*(k+2.*(1.-k)*t)
		var n=(vel.cross(lateral)+Vector3.UP*.42).normalized()
		var cap=width*(.52-.514*t*t)*(.95+.15*sin(t*PI))
		var l=end-lateral*cap
		var r=end+lateral*cap
		if i:
			var s=float(i-1)/steps
			_v(prev_l,prev_n,c,0.,s)
			_v(l,n,c,0.,t)
			_v(prev_r,prev_n,c,1.,s)
			_v(prev_r,prev_n,c,1.,s)
			_v(l,n,c,0.,t)
			_v(r,n,c,1.,t)
		prev_l=l
		prev_r=r
		prev_n=n

func _stem(a:Vector3,b:Vector3,r0:float,r1:float,c:Color,sides:int):
	var axis=(b-a).normalized()
	var dx=axis.cross(Vector3.RIGHT).normalized()
	var dz=dx.cross(axis).normalized()
	for j in sides:
		var phase=TAU*j/sides
		var n=dx*cos(phase)+dz*sin(phase)
		var m=dx*cos(phase+TAU/sides)+dz*sin(phase+TAU/sides)
		_v(a+n*r0,n,c,0.,.65)
		_v(a+m*r0,m,c,1.,.65)
		_v(b+n*r1,n,c,0.,.97)
		_v(b+n*r1,n,c,0.,.97)
		_v(a+m*r0,m,c,1.,.65)
		_v(b+m*r1,m,c,1.,.97)

func sedge(kind:int):
	_start()
	var tall=kind==1
	var straw=kind==2
	var dry=Color("a18753").srgb_to_linear()
	var green=Color("636c35").srgb_to_linear()
	var fresh=Color("92a140").srgb_to_linear()
	var n=34 if tall else (33 if straw else 25)
	for i in n:
		var direction=_unit()
		var origin=direction*_r(.012,.181)
		var h=_r(.63,1.17) if tall else (_r(.23,.68) if straw else _r(.178,.55))
		var spread=_r(.17,.46) if tall else _r(.08,.36)
		var blade=green.lerp(fresh,_r(.0,.68))
		blade=blade.lerp(dry,_r(.48,1.) if straw else _r(.0,.21))
		if rng.randf()<.13:blade=Color("917546").srgb_to_linear()
		var width=_r(.014,.038) if tall else _r(.012,.029)
		_strip(origin,direction,h,spread,width,_r(.44,1.18),blade,5 if tall else 4)
	if tall:
		for i in 3:
			var direction=_unit()
			var a=direction*_r(.07,.19)
			var b=a+Vector3.UP*_r(.78,1.24)+direction*_r(.05,.22)
			var up=(b-a).normalized()
			var c=b+up*_r(.12,.221)
			var brown=Color("562c16").srgb_to_linear().lerp(Color("754a34").srgb_to_linear(),_r(.0,.68))
			brown.a=.61
			var w=_r(.0119,.0186)
			_stem(a,b,.008,.0059,green,4)
			_stem(b-up*.017,b,.006,w,brown,7)
			_stem(b,c,w,w*.96,brown,7)
			_stem(c,c+up*.016,w*.96,.002,brown,7)
			_stem(c+up*.015,c+up*.086,.0023,.0006,dry,3)
	if straw:
		for i in 5:
			var dir=_unit()
			var a=dir*_r(.05,.163)
			var b=a+dir*_r(.08,.34)+Vector3.UP*_r(.35,.62)
			_stem(a,b,.004,.0026,dry,3)
			for j in 4:
				_strip(b+Vector3.UP*(j*.018),_unit(),_r(.085,.156),_r(.041,.068),.014,.54,Color("b39b67").srgb_to_linear(),2)
	return _mesh()

func lily():
	_start()
	for i in 11:
		var center=_unit()*sqrt(rng.randf())*.59+Vector3.UP*.002*i
		var heading=_r(0,TAU)
		var size=_r(.077,.153)
		var hue=Color("2c4b27").srgb_to_linear().lerp(Color("697a3c").srgb_to_linear(),rng.randf())
		hue.a=.0
		for j in 23:
			var a=heading+.255*j
			var b=a+.255
			var up=Vector3.UP
			var p=Vector3(sin(a)*.86,.05+.044*cos(a*3.),cos(a))
			var q=Vector3(sin(b)*.86,.05+.044*cos(b*3.),cos(b))
			_v(center,up,hue,.5,.0)
			_v(center+q*size,(up-q*.12).normalized(),hue,1.,1.)
			_v(center+p*size,(up-p*.12).normalized(),hue,.0,1.)
	return _mesh()

func stones(chunky:bool):
	_start()
	for i in (5 if chunky else 15):
		var t=_r(.0,TAU)
		var d=sqrt(rng.randf())
		var organ=Vector3(cos(t),0.,sin(t)*.62)*d
		var r=_r(.136,.49) if chunky else _r(.026,.149)
		var tint=Color("d3c9bb").srgb_to_linear().lerp(Color("767776").srgb_to_linear(),rng.randf())
		var size=Vector3(_r(.71,1.37),_r(.41,.88),_r(.69,1.13))*r
		var pos=organ*(1.2 if chunky else .67)+Vector3.UP*size.y*.08
		var rings=5 if chunky else 4
		var sides=10 if chunky else 6
		var row=[]
		for a in rings:
			var y=float(a)/(rings-1.)*2.-1.
			var ring=[]
			for j in sides:
				var da=t+TAU*j/sides
				var xz=Vector3(cos(da),0.,sin(da))
				var q=pow(1.-pow(absf(y*.968),2.76),.48)
				var axis=xz*q*_r(.85,1.11)+Vector3.UP*(y+_r(-.12,.12))
				var n=(axis+Vector3.UP*(.24*y)).normalized()
				ring.append([pos+axis*size,n])
			for j in sides:
				var k=(j+1)%sides
				if a:
					_v(row[j][0],row[j][1],tint,0.,0.)
					_v(row[k][0],row[k][1],tint,1.,0.)
					_v(ring[j][0],ring[j][1],tint,0.,1.)
					_v(row[k][0],row[k][1],tint,1.,0.)
					_v(ring[k][0],ring[k][1],tint,1.,1.)
					_v(ring[j][0],ring[j][1],tint,0.,1.)
				if a==rings-1:
					_v(ring[j][0],ring[j][1],tint,0.,1.)
					_v(ring[k][0],ring[k][1],tint,1.,1.)
					_v(pos+Vector3.UP*size.y*1.062,Vector3.UP,tint,.5,.5)
			row=ring
	return _mesh()
