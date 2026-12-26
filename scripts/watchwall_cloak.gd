extends RefCounted

# The walking uniform has no authored texture coordinates. Keep the
# original bind pose in a pair of UV channels. Cloth, badges and the
# edge of the leather straps then stay in place as the skeleton moves.
# All patrols share one skinned mesh and a single surface.
var mesh
var mat=ShaderMaterial.new()
var points=PackedVector3Array()
var normals=PackedVector3Array()
var bones=PackedInt32Array()
var weights=PackedFloat32Array()
var uv=PackedVector2Array()
var uv2=PackedVector2Array()
var indices=PackedInt32Array()

func _init(kit):
	mat.shader=preload("res://scripts/watchwall_cloak.gdshader")
	mat.set_shader_parameter("grain",kit.mats.rust.albedo_texture)

func wear(actor,index):
	for part in actor.find_children("*","MeshInstance3D",true,false):
		if part.skin==null or part.mesh==null or part.mesh.get_surface_count()!=11:continue
		if part.mesh.surface_get_material(0).resource_name!="Soldier_Clothes":continue
		if mesh==null:_tailor(part)
		for j in part.mesh.get_surface_count():part.set_surface_override_material(j,null)
		part.mesh=mesh
		part.set_instance_shader_parameter("unit",float(index))
		return

func _tailor(part):
	for j in part.mesh.get_surface_count():
		var attrs=part.mesh.surface_get_arrays(j)
		var offset=points.size()
		for p in attrs[Mesh.ARRAY_VERTEX]:
			uv.append(Vector2(p.x,p.y))
			uv2.append(Vector2(p.z,j))
		points.append_array(attrs[Mesh.ARRAY_VERTEX])
		normals.append_array(attrs[Mesh.ARRAY_NORMAL])
		bones.append_array(attrs[Mesh.ARRAY_BONES])
		weights.append_array(attrs[Mesh.ARRAY_WEIGHTS])
		for id in attrs[Mesh.ARRAY_INDEX]:indices.append(offset+id)
	var neck=-1
	var chest=-1
	for j in part.skin.get_bind_count():
		var bone=part.skin.get_bind_name(j)
		if bone=="mixamorig_Neck":neck=j
		if bone=="mixamorig_Spine2":chest=j
	if neck!=-1 and chest!=-1:
		_cowl(neck,chest)
		_webbing(chest)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_BONES]=bones
	arrays[Mesh.ARRAY_WEIGHTS]=weights
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=uv2
	arrays[Mesh.ARRAY_INDEX]=indices
	mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,mat)
	points.clear()
	normals.clear()
	bones.clear()
	weights.clear()
	uv.clear()
	uv2.clear()
	indices.clear()

func _sew(p,n,id,primary,secondary,factor):
	points.append(p)
	normals.append(n)
	bones.append(primary)
	bones.append(secondary)
	bones.append(0)
	bones.append(0)
	weights.append(factor)
	weights.append(1.-factor)
	weights.append(.0)
	weights.append(.0)
	uv.append(Vector2(p.x,p.y))
	uv2.append(Vector2(p.z,id))

func _join(i,span):
	for j in [i,i+span,i+1,i+1,i+span,i+span+1]:indices.append(j)

func _cowl(neck,chest):
	var profile=[
		Vector2(.126,1.697),Vector2(.176,1.714),Vector2(.179,1.728),Vector2(.167,1.743),
		Vector2(.162,1.751),Vector2(.172,1.765),Vector2(.163,1.779),Vector2(.156,1.784),
		Vector2(.162,1.803),Vector2(.155,1.821),Vector2(.132,1.837),Vector2(.097,1.838)]
	const SEGMENTS=43
	for j in profile.size():
		var prev=profile[maxi(0,j-1)]
		var next=profile[mini(profile.size()-1,j+1)]
		var slope=(next-prev).normalized()
		for i in SEGMENTS+1:
			var t=TAU*i/SEGMENTS
			var rad=Vector3(sin(t),0.,cos(t))
			var fold=sin(t*4.+j*.19)*.0042+cos(9.*t-j*.373)*.0027
			var dip=pow(maxf(.0,cos(t+.574)),4.)*.069
			var hem=(1.0-j/11.)
			var p=rad*(profile[j].x+fold)
			p.z*=1.063
			p.z+=.007
			p.y=profile[j].y-.022*cos(t-.557+j*.107)-dip*hem+fold*.46
			var normal=(rad*slope.y-Vector3.UP*slope.x).normalized()
			_sew(p,normal,11,neck,chest,.19+.734*(1.-hem))
			if i>0 and j>0:_join(points.size()-SEGMENTS-3,SEGMENTS+1)

func _webbing(chest):
	var across=Vector3(.768,.64,0.)
	const COUNT=24
	var start=points.size()
	for j in COUNT+1:
		var u=float(j)/COUNT
		var x=.139-u*.203
		var y=1.414+.259*u
		var z=.197-.034*pow(absf(2.*u-1.),2.)-.031*smoothstep(.83,1.,u)
		for v in [-1.,-.81,.81,1.]:
			var p=Vector3(x,y,z)+across*.029*v
			p.z+=.0057*(1.-absf(v))
			_sew(p,Vector3.BACK,12,chest,chest,1.)
	for j in COUNT:
		for i in 3:_join(start+j*4+i,4)
