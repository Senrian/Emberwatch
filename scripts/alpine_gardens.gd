extends RefCounted

# Repeated clusters share one mesh, each with its own wind phase. Stalks
# and each individual leaf and blossom are geometry even on close balconies.
var rng=RandomNumberGenerator.new()
var verts
var colors
var norms
var wind
var ids
var collections=[[],[],[],[]]

func _vertex(pos,n,tint):
	verts.append(pos)
	norms.append(n)
	colors.append(tint)
	wind.append(Vector2(pos.x,pos.y))

func _leaf(a,b,width,lean,col):
	var x=b-a
	var cross=Vector3(lean.x,lean.y,lean.z).normalized()*width
	var normal=x.cross(cross).normalized()
	if normal.y<.0:normal= -normal
	var start=verts.size()
	_vertex(a,normal,col*.61)
	_vertex(a.lerp(b,.44)+cross,normal,col*.83)
	_vertex(a.lerp(b,.44)-cross,normal,col*.9)
	_vertex(b,normal,col*1.26)
	ids.append_array(PackedInt32Array([start,start+2,start+1,start+2,start+3,start+1]))

func _cluster(seed_value):
	rng.seed=1316+1321*seed_value
	verts=PackedVector3Array()
	norms=PackedVector3Array()
	colors=PackedColorArray()
	wind=PackedVector2Array()
	ids=PackedInt32Array()
	var palette=[["b82d2c","f04732","a91f28"],["fcfbde","ffe2c8","fef2c6"],["926aaf","776cc0","c598ba"],["ef8f2c","faba36","ead760"]][seed_value]
	for j in 17:
		var x=rng.randf_range(-.216,.216)
		var z=rng.randf_range(-.092,.092)
		var a=Vector3(x*.81,-.015,z*.83)
		var b=Vector3(x,rng.randf_range(.125,.293)-absf(x)*.23,z)
		var vec=(b-a).normalized()
		var shade=Color("41732c").srgb_to_linear()*rng.randf_range(.56,1.447)
		_leaf(a,b,.004,Vector3(1.,.0,.0),shade)
		for q in 6:
			var base=a.lerp(b,rng.randf_range(.1,.93))
			var t=rng.randf_range(.0,TAU)
			var tip=base+Vector3(rng.randf_range(.049,.117),rng.randf_range(-.043,.098),.0).rotated(Vector3.UP,t)
			_leaf(base,tip,rng.randf_range(.011,.031),Vector3(.0,.2,1.).rotated(Vector3.UP,t),shade)
		var facing=Vector3(.0,rng.randf_range(.27,.98),rng.randf_range(.1,.75)).rotated(Vector3.UP,rng.randf_range(.0,TAU)).normalized()
		var h=facing.cross(Vector3.RIGHT).normalized()
		var tint=Color(palette[rng.randi()%3]).srgb_to_linear()
		var radius=rng.randf_range(.023,.049)
		for q in 6:
			var curvature=h.rotated(facing,TAU*q/6.)
			var outer=b+curvature*radius+facing*(radius*.26)
			_leaf(b,outer,radius*.433,curvature.cross(facing),tint)
		_leaf(b+h*.011+facing*.007,b-h*.011+facing*.007,.012,h.cross(facing),Color("ffc52b").srgb_to_linear())
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=verts
	a[Mesh.ARRAY_NORMAL]=norms
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV]=wind
	a[Mesh.ARRAY_INDEX]=ids
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh

func add(frame,p,scale,j,color_index):
	collections[color_index%4].append(frame*Transform3D(Basis(Vector3.UP,j).scaled_local(Vector3.ONE*scale),p))

func build(root):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/alpine_petals.gdshader")
	for j in 4:
		var list=collections[j]
		if list.is_empty():continue
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=_cluster(j)
		m.instance_count=list.size()
		for i in list.size():m.set_instance_transform(i,list[i])
		var n=MultiMeshInstance3D.new()
		root.add_child(n)
		n.multimesh=m
		n.material_override=mat
		n.cast_shadow=0
		n.visibility_range_end=121.
		n.visibility_range_end_margin=5.
		list.clear()
