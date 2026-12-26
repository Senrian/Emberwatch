extends RefCounted
# Small meshes, one per species. Leaves have curved faces with an actual
# profile, stems, radial petals and independently lit centres.
const UP=Vector3.UP
const RIGHT=Vector3.RIGHT
const FORWARD=Vector3.BACK
var meshes={}
var foliage
var verts=PackedVector3Array()
var norms=PackedVector3Array()
var tex=PackedVector2Array()
var hues=PackedColorArray()
var ids=PackedInt32Array()
var rng=RandomNumberGenerator.new()

func _init():
	rng.seed=47891
	foliage=ShaderMaterial.new()
	foliage.shader=preload("res://scripts/south_meadow.gdshader")
	for tag in ["bank","copper","lily","rose","rush","tea","bamboo","rice","vine","iris"]:
		match tag:
			"bank":_grass(21)
			"copper":_grass(21,true)
			"lily":_flowers(4,["f6c85d","fff3c6","ef8754"])
			"rose":_flowers(5,["d76e78","efbaa5","d33f5e"])
			"iris":_flowers(5,["a28bd1","84a5c9","d1b7e1"])
			"rush":_plume(6)
			"tea":_tea()
			"bamboo":_bamboo()
			"rice":_plume(7,true)
			"vine":_vine()
		meshes[tag]=_seal()

func _seal():
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=norms
	data[Mesh.ARRAY_TEX_UV]=tex
	data[Mesh.ARRAY_COLOR]=hues
	data[Mesh.ARRAY_INDEX]=ids
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,foliage)
	verts=PackedVector3Array()
	norms=PackedVector3Array()
	tex=PackedVector2Array()
	hues=PackedColorArray()
	ids=PackedInt32Array()
	return mesh

func _around(t):
	return Vector3(cos(t),.0,sin(t))

func _range(a,b):
	return rng.randf_range(a,b)

func _v(p,n,s,t,tone):
	verts.append(p)
	norms.append(n.normalized())
	tex.append(Vector2(s,t))
	hues.append(Color(tone))

func _quad(a,b,c,d,n,tone,low=.0,high=1.):
	var j=verts.size()
	_v(a,n,0.,low,tone)
	_v(b,n,1.,low,tone)
	_v(c,n,.0,high,tone)
	_v(d,n,1.,high,tone)
	ids.append_array(PackedInt32Array([j,j+1,j+2,j+2,j+1,j+3]))

func _blade(a,b,wide,bend,tone,low=.0,top=1.):
	var i=verts.size()
	var n=wide.cross(b-a).normalized()
	if n.y<.0:n=-n
	var m=a.lerp(b,.52)+bend
	var coat=(low+top)*.5
	_v(a,n,.5,low,tone)
	_v(m+wide,n+wide,.0,coat,tone)
	_v(m-wide,n-wide,1.,coat,tone)
	_v(b,n-bend,.5,top,tone)
	ids.append_array(PackedInt32Array([i,i+1,i+2,i+1,i+3,i+2]))

func _stem(a,b,width,tone,lo=.0,hi=1.):
	for v in [RIGHT,FORWARD]:
		var edge=v*width
		var n=v.cross(b-a)
		_quad(a-edge,a+edge,b-edge*.631,b+edge*.631,n,tone,lo,hi)

func _grass(n,autumn=false):
	var shades=["8e9849","8ca040","9e9e54","6e862f","749248","899950"]
	if autumn:shades=["d49d64","cb8548","d3b369","ddb064","c2a665","a39849"]
	for i in n:
		var dir=_around(i*2.3984)
		var pos=dir*_range(.01,.327)
		var h=_range(.176,.49)
		var axis=dir.cross(UP)*_range(.007,.021)
		var end=pos+dir*_range(.091,.236)+UP*h
		_blade(pos-UP*.07,end,axis,UP*_range(.097,.153)-dir*.06,shades[i%6])

func _flowers(count,colors):
	for i in count:
		var dir=_around(2.314*i)
		var base=dir*.237
		var top=base+UP*_range(.282,.662)+dir*.076
		_stem(base-UP*.06,top,.006,"7a8743")
		for j in 5:
			var point=base.lerp(top,j*.138)
			var spread=_around(j*2.421+i)
			_blade(point,point+spread*_range(.081,.191)+UP*.079,spread.cross(UP)*.037,UP*.048,"79954b",.231,.817)
		var normal=(UP+dir*.592).normalized()
		var a=normal.cross(RIGHT).normalized()
		var b=normal.cross(a).normalized()
		for j in 8:
			var t=TAU*j/8.
			var ray=a*cos(t)+b*sin(t)
			var tone=colors[i%colors.size()]
			_blade(top,top+ray*.071+normal*_range(.006,.041),ray.cross(normal)*.025,normal*.014,tone,.841,1.)
		_quad(top-a*.023-b*.023+normal*.015,top+a*.023-b*.023+normal*.015,top-a*.023+b*.023+normal*.015,top+a*.023+b*.023+normal*.015,normal,"ed9a21",1.,1.)

func _plume(count,rice=false):
	for j in count:
		var axis=_around(j*2.334)
		var p=axis*_range(.088,.213)
		var top=p+UP*_range(.49,.893)+axis*.081
		_stem(p,top,.006,"918b4a")
		for i in 3:
			var dir=_around(j+i*2.27)
			var mid=p.lerp(top,i*.217)
			_blade(mid,mid+UP*.28+dir*.241,dir.cross(UP)*.027,UP*.154,"b9ad48" if rice else "949350")
		var tip=top+axis*.081+UP*(.073 if rice else .264)
		for i in 5:
			var q=_around(i*2.41)
			var end=tip+q*.036-UP*(.128 if rice else .067)*(.13*i)
			_blade(top,end,q.cross(UP)*.019,axis*.009+UP*.046,"e0bf63" if rice else "e4dbb8",.726,1.)

func _tea():
	for i in range(112):
		var dir=_around(i*2.3841)
		var dist=_range(.117,.721)
		var n=(UP*(.786-dist)+dir*dist).normalized()
		var p=dir*dist+UP*(.653-.441*dist*dist)
		p.x*=1.53
		var off=n.cross(dir).normalized()
		var a=p-UP*.212
		var b=p+n*.16+UP*_range(.017,.169)
		var color=["578534","6e9548","7d9842","8ea643","427135"][i%5]
		_blade(a,b,off*.087,UP*.041,color,.209,.963)
	for i in range(22):
		var v=_around(i*2.298)
		var p=Vector3(v.x*.927,.0,v.z*.602)
		_blade(p-UP*.122,p+UP*.539+v*.039,v.cross(UP)*.183,v*.077,"496b37",.077,.691)

func _bamboo():
	for i in 6:
		var stem=_around(i*1.056)
		var end=stem*_range(.328,.841)+UP*_range(.018,.241)
		_stem(Vector3.ZERO,end,.018,"52632b")
		for j in 7:
			var dir=_around(i*1.062+j*.517-.937)
			var a=end*(.456+j*.076)
			var b=a+dir*_range(.203,.418)-UP*_range(.054,.253)
			_blade(a,b,dir.cross(UP)*.036,UP*.083,"6e913e" if j%3 else "8ba54c",.423,.992)

func _vine():
	for i in 7:
		var start=RIGHT*(i*.101-.303)
		var end=start-UP*_range(.472,1.616)
		_stem(start,end,.009,"667238",.837,.737)
		for j in range(10):
			var point=start.lerp(end,j*.099)
			var dir=(_around(.973 if j%2 else 2.139)-UP*.612).normalized()
			var across=dir.cross(FORWARD).normalized()
			_blade(point,point+dir*.167,across*.099,FORWARD*.027,"749344" if j%2 else "497436",.421,.917)
