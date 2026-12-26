extends RefCounted
# Small foraging props, built once per species and shared by all encounters.
# The fish hangs crosswise in the otter's jaws. The mushrooms break the
# surface under a cap of displaced earth and fallen needles.
var st=SurfaceTool.new()
var index=0
var region=.0
var rng=RandomNumberGenerator.new()

func _start():
	index=0
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func _vertex(p:Vector3,n:Vector3,c:Color):
	st.set_normal(n.normalized())
	st.set_color(Color(c.r,c.g,c.b,region))
	st.add_vertex(p)
	index+=1

func _face(a:int,b:int,c:int):
	st.add_index(a)
	st.add_index(b)
	st.add_index(c)

func _join(a:int,b:int,c:int,d:int):
	_face(a,b,c)
	_face(a,c,d)

func _finish():
	var material=ShaderMaterial.new()
	material.shader=preload("res://scripts/riverfolk_detail.gdshader")
	st.set_material(material)
	return st.commit()

func _sphere(center:Vector3,size:Vector3,c:Color,slices:int=10,rows:int=6):
	var a=index
	for i in rows+1:
		var t=PI*i/rows
		for j in slices:
			var phi=TAU*j/slices
			var n=Vector3(sin(t)*cos(phi),cos(t),sin(t)*sin(phi))
			_vertex(center+n*size,n/size,c)
			if i==0:continue
			var l=a+i*slices+j
			var r=a+i*slices+(j+1)%slices
			_join(l,r,r-slices,l-slices)

func _fin(points:Array,c:Color):
	var center=Vector3.ZERO
	for p in points:center+=p
	center/=points.size()
	var n=(points[1]-points[0]).cross(center-points[0]).normalized()
	var i=index
	_vertex(center,n,c)
	for p in points:_vertex(p,n,c*rng.randf_range(.69,1.31))
	for j in points.size():_face(i,i+j+1,i+(j+1)%points.size()+1)

func fish():
	_start()
	rng.seed=2871
	var levels=[[-.139,.015,.005],[-.123,.025,.024],[-.094,.035,.043],[-.063,.037,.049],[-.022,.036,.051],[.024,.032,.047],[.069,.021,.032],[.104,.012,.017],[.116,.009,.015]]
	var back=Color("2b5358").srgb_to_linear()
	var flank=Color("b9c0ad").srgb_to_linear()
	var silver=Color("d1d7dc").srgb_to_linear()
	for k in levels.size():
		var part=levels[k]
		for i in 18:
			var phase=TAU*i/18.
			var n=Vector3(.0,cos(phase),sin(phase))
			var p=Vector3(part[0],-.009+n.y*part[2],n.z*part[1])
			var tint=flank.lerp(back,smoothstep(.0,.72,n.y)).lerp(silver,smoothstep(.0,.49,-n.y))
			if i%3==1:tint*=.89
			if absf(n.y)<.29:tint=tint.lerp(Color(.44,.17,.103),.33)
			_vertex(p,n+Vector3.LEFT*(1.-smoothstep(.0,3.,k)),tint*rng.randf_range(.78,1.09))
			if k==0:continue
			var a=k*18+i
			var b=k*18+(i+1)%18
			_join(a,b,b-18,a-18)
	for i in range(1,17):_face(0,i,i+1)
	var amber=Color("985c2e").srgb_to_linear()
	_fin([Vector3(.101,.0,.0),Vector3(.157,.035,.0),Vector3(.161,.018,.0),Vector3(.146,-.009,.0),Vector3(.163,-.037,.0),Vector3(.16,-.052,.0),Vector3(.1,-.021,.0)],amber*.61)
	_fin([Vector3(-.018,.037,.0),Vector3(.012,.065,.0),Vector3(.046,.028,.0)],back)
	for s in [-1.,1.]:
		var eye=Vector3(-.111,.001,.026*s)
		_sphere(eye,Vector3(.008,.008,.003),Color(.53,.49,.16))
		_sphere(eye+Vector3.BACK*s*.002,Vector3(.0048,.005,.003),Color(.006,.009,.012))
		_fin([Vector3(-.064,-.009,.032*s),Vector3(-.042,-.019,.036*s),Vector3(-.018,-.037,.046*s),Vector3(-.051,-.033,.04*s)],amber)
		_fin([Vector3(.034,-.046,.013*s),Vector3(.068,-.056,.017*s),Vector3(.062,-.035,.01*s)],amber)
		for i in 8:
			var x=-.068+.017*i
			var f=maxf(.37,1.-pow((x+.027)*9.2,2.))
			_sphere(Vector3(x,.008,.033*f*s),Vector3(.003,.003,.002),back*.4,5,3)
	return _finish()

func _cap(center:Vector3,scale:float):
	var profile=[[-.023,.014,-.82],[.011,.023,-.31],[.058,.017,.18],[.092,.022,.0],[.096,.014,.54],[.08,.042,-.79],[.083,.062,-.49],[.095,.068,-.13],[.113,.063,.52],[.13,.042,1.13],[.136,.012,1.38],[.137,.001,1.55]]
	var a=index
	var tilt=Basis(Vector3.RIGHT,rng.randf_range(-.2,.28))*Basis(Vector3.BACK,rng.randf_range(-.21,.24))
	var vault=rng.randf_range(.84,1.28)
	var chalk=Color("d8c697").srgb_to_linear()
	var shade=Color("996a37").srgb_to_linear()
	var cap=Color("a34f23").lerp(Color("dd8733"),rng.randf_range(.04,.73)).srgb_to_linear()
	for j in profile.size():
		region=.97 if j>=7 else .63
		var part=profile[j]
		var y=part[0]*minf(1.,vault*.24+.793)
		for i in 17:
			var theta=TAU*i/17.
			var r=Vector3(cos(theta),0.,sin(theta))
			var radius=part[1]*(1.+.067*sin(3.*theta)+.082*sin(5.*theta+2.)+.025*sin(9.*theta+.17*j))*(vault if j>=5 else 1.)
			var normal=r*cos(part[2])+Vector3.UP*sin(part[2])
			var spot=Vector3(-y*.085,y+radius*.061*cos(theta*3.+.28*j),y*.16)
			var tint=chalk.lerp(shade,.129+.26*(i%2)) if j<7 else cap.lerp(shade,.23+.19*sin(theta))
			if j==7:tint=chalk.lerp(cap,.61)
			_vertex(center+tilt*(spot+r*radius)*scale,tilt*normal,tint*rng.randf_range(.8,1.13))
			if j==0:continue
			var left=a+j*17+i
			var right=a+j*17+(i+1)%17
			_join(left,right,right-17,left-17)

func cache_mesh():
	_start()
	rng.seed=3779
	for j in 5:
		var p=Vector3.RIGHT.rotated(Vector3.UP,j*2.397)*(.037+.065*sqrt(j))
		_cap(p,rng.randf_range(.68,1.29))
	region=.331
	for i in 40:
		var r=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
		var p=r*rng.randf_range(.037,.31)
		var rock=Vector3(.073,.043,.071)*rng.randf_range(.46,1.11)
		var shade=Color("654628").srgb_to_linear()*rng.randf_range(.37,1.03)
		_sphere(p,rock,shade,6,4)
		var side=r.cross(Vector3.UP)
		var tip=p+Vector3.UP*(rock.y+.012)
		_fin([tip-r*.073,tip+side*.013,tip+r*.047-Vector3.UP*.011,tip-side*.015],Color(.24,.121,.047)*rng.randf_range(.49,1.15))
	return _finish()
