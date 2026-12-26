extends RefCounted
# Boards and fasteners are grouped by surface. Only the sash, instrument
# pointers, weather vane and moving equipment need their own transforms.
const UP=Vector3.UP
const EAST=Vector3.RIGHT
const SOUTH=Vector3.BACK
const ZERO=Vector3.ZERO
const OAK="b28d69"
const LIGHT="d4ae7f"
const SHELL="733f2c"
const WALNUT="704b31"
const PINE="344d46"
const METAL="3c4143"
const GOLD="cb9856"
const PAINT="b0482a"
const WHITE="eddfbf"
const ICE="e0edf8"
var k
var root
var solid
var materials={}
var groups={}
var rings={}
var random=RandomNumberGenerator.new()
var lights=[]
var limit=181.

func _init(parent,kit):
	k=kit
	root=parent
	random.seed=9854
	solid=StaticBody3D.new()
	solid.name="TimberAndGlass"
	root.add_child(solid)
	for key in ["base","block","timber","boards","frost","trim","rust","steel","glow"]:
		materials[key]=k.mats.get(key,k.mats.base)
	materials.timber=k.mats.boards.duplicate()
	materials.timber.uv1_scale=Vector3.ONE/2.2
	materials.trim=k.mats.wood
	for item in [["bronze",.695,.348],["enamel",.27,.501],["iron",.59,.603],["cloth",.0,.955]]:
		var m=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		m.metallic=item[1]
		m.roughness=item[2]
		materials[item[0]]=m

func between(a,b):
	return random.randf_range(a,b)

func axis(d):
	return Vector3(cos(d),.0,sin(d))

func frame(v,hint=SOUTH):
	var u=v.normalized()
	var ref=hint if absf(u.dot(hint))<.998 else (EAST if absf(u.x)<.94 else UP)
	var side=u.cross(ref).normalized()
	return Basis(side,u,side.cross(u))


func emit(shape,p,orientation,tone,surface):
	# A handful of common fade ranges keeps similar fittings in a single batch.
	var radius=57. if limit<85. else (176. if limit<199. else (425. if limit<512. else 1036.))
	var key=[shape,surface,radius]
	if not groups.has(key):groups[key]=[]
	groups[key].append([Transform3D(orientation,p),Color(tone)])

func board(p,size,tone=OAK,surface="timber",rot=Basis.IDENTITY):
	emit(k.meshes.box,p,rot.scaled_local(size),tone,surface)

func block(p,size,tone=OAK,surface="timber",rot=Basis.IDENTITY):
	board(p,size,tone,surface,rot)
	return collider(p,size,rot)

func collider(p,size,rot=Basis.IDENTITY):
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	shape.transform=Transform3D(rot,p)
	solid.add_child(shape)
	return shape

func pole(p,height,r,tone=METAL,surface="iron",normal=UP,kind="round"):
	emit(k.meshes[kind],p,frame(normal).scaled_local(Vector3(2.*r,height,2.*r)),tone,surface)

func sphere(p,r,tone=GOLD,surface="bronze"):
	emit(k.meshes.ball,p,Basis.IDENTITY.scaled_local(Vector3.ONE*r*2.),tone,surface)

func strip(a,b,width,tone=OAK,surface="timber",depth=.0):
	var d=b-a
	var ref=EAST if absf(d.normalized().z)>.86 else SOUTH
	board((a+b)*.5,Vector3(width,d.length()+.007,depth if depth>.0 else width),tone,surface,frame(d,ref))

func rod(a,b,r,tone=METAL,surface="iron",mesh="pipe"):
	if a.distance_squared_to(b)>.00000001:pole((a+b)*.5,a.distance_to(b),r,tone,surface,b-a,mesh)


func hoop(p,r,wire,tone=GOLD,normal=UP,surface="bronze",steps=28):
	# Share a normalized torus for the same gauge of wire.
	var ratio=clampf(snappedf(wire/r,.035),.035,.315)
	var segments=24 if steps<32 else 42
	var key=Vector2(ratio,segments)
	if not rings.has(key):
		var torus=TorusMesh.new()
		torus.inner_radius=1.-ratio
		torus.outer_radius=1.+ratio
		torus.rings=segments
		torus.ring_segments=6
		rings[key]=torus
	emit(rings[key],p,frame(normal).scaled_local(Vector3.ONE*r),tone,surface)

func lamp(p,energy,size,tint="ffb65e"):
	var bulb=OmniLight3D.new()
	bulb.light_color=Color(tint)
	bulb.light_energy=energy
	bulb.position=p
	bulb.omni_range=size
	bulb.distance_fade_enabled=true
	bulb.distance_fade_begin=44.
	bulb.distance_fade_length=28.
	root.add_child(bulb)
	lights.append([bulb,energy,between(.0,TAU)])
	return bulb

func text(words,p,size,tint=WHITE,turn=.0,shaded=false):
	var sign=Label3D.new()
	sign.text=words
	sign.font=k.font
	sign.font_size=82
	sign.pixel_size=size/82.
	sign.outline_size=0
	sign.modulate=Color(tint)
	sign.double_sided=false
	sign.shaded=shaded
	sign.visibility_range_end=minf(104.,limit)
	sign.visibility_range_end_margin=7.
	sign.position=p
	sign.rotation.y=turn
	sign.cast_shadow=0
	root.add_child(sign)
	return sign

func model(id,p,angle=.0,factor=1.,distance=79.):
	return k.model(id,p,angle,Vector3.ONE*factor,distance,root)

func fixture(parent,p,size,tint,metal=.49,rough=.483,shape="box",orientation=Basis.IDENTITY):
	var mat=tint if tint is Material else k.uniform(tint,metal,rough)
	var part=k.part(parent,p,Vector3.ONE,mat,shape)
	part.basis=orientation.scaled_local(size)
	part.visibility_range_end=limit
	part.visibility_range_end_margin=7.
	return part

func pivot(p,name):
	var node=Node3D.new()
	node.name=name
	node.position=p
	root.add_child(node)
	return node

func flush():
	for entry in groups:
		var parts=groups[entry]
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.mesh=entry[0]
		batch.instance_count=parts.size()
		for idx in parts.size():
			batch.set_instance_transform(idx,parts[idx][0])
			batch.set_instance_color(idx,parts[idx][1])
		var instance=MultiMeshInstance3D.new()
		instance.multimesh=batch
		instance.material_override=materials[entry[1]]
		instance.visibility_range_end=entry[2]
		instance.visibility_range_end_margin=minf(18.,entry[2]*.08)
		if entry[1] in ["glow","lens","glass"] or entry[2]<60.:instance.cast_shadow=0
		root.add_child(instance)
	groups.clear()
