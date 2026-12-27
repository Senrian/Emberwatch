extends SceneTree
# Pack the surface model once. A headless road survey needs no rendering
# meshes and also serves as the physics contract of the offline strip baker.
const DIR="res://assets/east30_viaduct/"
const LIMIT=47
const UP=Vector3.UP

func _faces(array,a,b,c,d):
	array.append(a)
	array.append(c)
	array.append(b)
	array.append(b)
	array.append(c)
	array.append(d)

func _body(r,start,end):
	var faces=PackedVector3Array()
	var anchor=r.line[start]
	for i in range(start,end):
		var c=r.line[i]-anchor
		var d=r.line[i+1]-anchor
		# Godot reduces large world coordinates to single precision at
		# the surface query. A 12 mm lap closes exact edge hits as well.
		var lap=(d-c).normalized()*.012
		c-=lap
		d+=lap
		var side=r.right[i]
		var side2=r.right[i+1]
		var width=r.rim[i]
		var width2=r.rim[i+1]
		var lateral=width*side
		var lateral2=width2*side2
		# Top of the reinforced box girder. Shared edge vertices retain
		# continuous tangent grade at the joins between collision patches.
		_faces(faces,c-lateral,c+lateral,d-lateral2,d+lateral2)
		if r.s[i]<9.5 or r.s[i]>r.s[-1]-6.2:continue
		for sign0 in [-1.,1.]:
			var p=c+side*(width-.214)*sign0
			var q=d+side2*(width2-.214)*sign0
			var height=1.356 if r.s[i]>28. else 1.186
			_faces(faces,p,p+UP*height,q,q+UP*height)
			if r.s[i]>81. and r.s[i]<r.s[-1]-23.1:
				var a=c+side*4.593*sign0
				var b=d+side2*4.593*sign0
				_faces(faces,a,a+UP*.836,b,b+UP*.836)
		if r.id=="fog" and r.s[i]>697. and r.s[i]<759.:
			_faces(faces,c-lateral+UP*6.12,c+lateral+UP*6.12,d-lateral2+UP*6.12,d+lateral2+UP*6.12)
	var shape=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	return [anchor,shape]

func _pack(item):
	var result={"id":item.id,"kind":int(item.kind),"line":PackedVector3Array(),"right":PackedVector3Array(),
		"s":PackedFloat32Array(),"rim":PackedFloat32Array(),"air":PackedFloat32Array(),"base":PackedFloat32Array(),
		"extent":Rect2(),"shapes":[]}
	for j in item.points.size():
		var p=item.points[j]
		var data=item.section[j]
		var pt=Vector3(p[0],p[1],p[2])
		assert(pt.is_finite())
		var edge=Vector3(data[1],data[3],data[2])
		result.line.append(pt)
		result.s.append(data[0])
		result.rim.append(data[4])
		result.air.append(data[5])
		result.right.append(edge)
		for i in range(6,11):result.base.append(data[i])
		if j==0:result.extent=Rect2(Vector2(pt.x,pt.z),Vector2.ZERO)
		else:result.extent=result.extent.expand(Vector2(pt.x,pt.z))
	var count=result.line.size()
	result.extent=result.extent.grow(42.)
	for j in range(0,count-1,LIMIT):
		result.shapes.append(_body(result,j,mini(j+LIMIT,count-1)))
	return result

func _initialize():
	var survey=JSON.parse_string(FileAccess.get_file_as_string(DIR+"roads.trail"))
	assert(survey and survey.roads.size()==2 and survey.version==1)
	var branches=[]
	var cut=PackedVector3Array()
	for row in survey.cut:
		cut.append(Vector3(row[0],row[2],row[1]))
	for route in survey.roads:
		var b=_pack(route)
		print(route.id," ",b.line.size()," stations ",b.shapes.size()," collision patches ",b.s[-1]," m")
		branches.append(b)
	var bag=Resource.new()
	bag.set_meta("roads",branches)
	bag.set_meta("cut",cut)
	var code=ResourceSaver.save(bag,DIR+"survey.res",ResourceSaver.FLAG_COMPRESS)
	quit(0 if code==OK else 1)
