extends RefCounted
# Roadside cells are independent of the village streaming schedule.
# Attach the few immediate safety surfaces even on a long jump. Visuals
# beyond that radius have a separate work budget and shorter detail LOD.
const CACHE="res://assets/east30_marches/verges.res"
const TILE=256.
const LOAD=619.
const KEEP=731.
var k
var archive:Resource
var cells={}
var live={}
var pending=[]
var last=Vector2.INF
var frame=-1
var counters={}

func _init(parts,path:String=CACHE):
	k=parts
	if not ResourceLoader.exists(path):return
	archive=load(path)
	cells=archive.get_meta("verges")
	counters=archive.get_meta("counts")

func _wake(at:Vector2i):
	if live.has(at):return
	var data=cells[at]
	var pivot:Vector3=data[0]
	var body=StaticBody3D.new()
	body.position=pivot
	if not data[2].is_empty():
		var hull=ConcavePolygonShape3D.new()
		hull.backface_collision=true
		hull.set_faces(data[2])
		body.shape_owner_add_shape(body.create_shape_owner(body),hull)
	for batch in data[1]:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		var plant=batch[0]=="vine"
		mm.use_colors=not plant
		mm.use_custom_data=plant
		mm.mesh=k.meshes[batch[1]]
		mm.instance_count=batch[2].size()/16
		mm.buffer=batch[2]
		var surface=MultiMeshInstance3D.new()
		surface.multimesh=mm
		surface.material_override=k.mats[batch[0]]
		surface.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		surface.visibility_range_end=batch[3]
		surface.visibility_range_end_margin=minf(33.,batch[3]*.066)
		if plant:surface.lod_bias=.311
		if batch[3]<371.:surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(surface)
	k.root.add_child(body)
	live[at]=body

func _retire(key:Vector2i):
	live[key].queue_free()
	live.erase(key)

func _distance(key:Vector2i,p:Vector2)->float:
	var a=Vector2(key)*TILE
	return p.distance_squared_to(p.clamp(a,a+Vector2.ONE*TILE))

func contact(p:Vector2,force:bool):
	if cells.is_empty():return
	if force or p.distance_squared_to(last)>44.*44.:
		last=p
		pending.clear()
		for key in live.keys():
			if _distance(key,p)>KEEP*KEEP:_retire(key)
		var center=Vector2i((p/TILE).floor())
		for x in range(center.x-3,center.x+4):
			for z in range(center.y-3,center.y+4):
				var key=Vector2i(x,z)
				if live.has(key) or not cells.has(key):continue
				var distance=_distance(key,p)
				if distance<121.*121.:_wake(key)
				elif distance<LOAD*LOAD:pending.append([distance,key])
		pending.sort_custom(func(a,b):return a[0]>b[0])
	if pending.is_empty() or frame==Engine.get_process_frames():return
	frame=Engine.get_process_frames()
	_wake(pending.pop_back()[1])

func stop():
	pending.clear()
	for key in live.keys():_retire(key)
	frame=-1
	last=Vector2.INF
