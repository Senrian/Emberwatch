extends RefCounted
const StreamJobs=preload("res://scripts/stream_jobs.gd")
# Only the silhouette is resident. Request finer meshes in the background.
# Boats and hikers share a cropped, 8 m collision grid. The hollow room,
# skylight and sea arch stay open on every level.
const PATH="res://assets/east30_ibera/"
const SURFACE=preload("res://scripts/east30_ibera_cavern.gdshader")
const SIDE=8.
var mat=ShaderMaterial.new()
var pieces=[]
var root=Node3D.new()
var observer
var cells={}
var occupied={}
var contacts=[]
var queued={}
var last=Vector2.INF
var last_frame=-1
var builds_us=0
var count=0

func _init(survey):
	observer=survey.observer
	root.name="TidalCaverns"
	survey.root.add_child(root)
	mat.shader=SURFACE
	mat.set_shader_parameter("stone",preload("res://assets/north/rock_face_03_Diffuse.jpg"))
	mat.set_shader_parameter("detail",preload("res://assets/north/rock_face_03_nor_gl.jpg"))
	mat.set_shader_parameter("mineral",preload("res://assets/shoreline/low_tide_rocks_Diffuse.jpg"))
	mat.set_shader_parameter("dirt",survey.ground.get_shader_parameter("dirt"))
	var archive=load(PATH+"karst.res")
	cells=archive.get_meta("cells")
	var points=archive.get_meta("anchors")
	for i in points.size():
		var node=MeshInstance3D.new()
		node.position=points[i]
		node.visibility_range_end=2317.
		node.visibility_range_end_margin=51.
		node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override=mat
		root.add_child(node)
		var base=load(PATH+"karst_%d_2.res"%i)
		node.mesh=base
		pieces.append({"id":i,"visual":node,"levels":[null,null,base],"stage":2,"target":2})

func _switch(piece):
	var tier=piece.target
	if piece.stage==tier:return
	if not piece.levels[tier]:
		var path=PATH+"karst_%d_%d.res"%[piece.id,tier]
		if not queued.has(path) and StreamJobs.request(path,"ArrayMesh")==OK:
			queued[path]=[piece,tier]
		return
	piece.visual.mesh=piece.levels[tier]
	piece.stage=tier
	piece.visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tier<2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in tier:piece.levels[j]=null

func _collect():
	for path in queued.keys():
		var status=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		var work=queued[path]
		queued.erase(path)
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			var mesh=StreamJobs.take(path)
			var piece=work[0]
			if piece.target==work[1]:
				piece.levels[work[1]]=mesh
				_switch(piece)

func _solid(key):
	var start=Time.get_ticks_usec()
	var data=cells[key]
	var hull=ConcavePolygonShape3D.new()
	hull.backface_collision=true
	hull.set_faces(data[1].decompress(data[0],FileAccess.COMPRESSION_ZSTD).to_vector3_array())
	var body=StaticBody3D.new()
	body.position=Vector3(key.x*SIDE,.0,key.y*SIDE)
	body.shape_owner_add_shape(body.create_shape_owner(body),hull)
	root.add_child(body)
	occupied[key]=body
	builds_us=maxi(builds_us,Time.get_ticks_usec()-start)
	count+=1

func _distance(p:Vector2,key:Vector2i):
	var corner=Vector2(key)*SIDE
	return p.distance_squared_to(p.clamp(corner,corner+Vector2.ONE*SIDE))

func _plan(p:Vector2):
	last=p
	contacts.clear()
	var range_m=INF
	for piece in pieces:
		var q=piece.visual.position
		var distance=p.distance_to(Vector2(q.x,q.z))
		range_m=minf(distance,range_m)
		var tier=2
		if distance<572. or (piece.stage<=1 and distance<653.):tier=1
		if not observer.fast and (distance<151. or (distance<193. and piece.stage==0)):tier=0
		piece.target=tier
		_switch(piece)
	for key in occupied.keys():
		if _distance(p,key)>121.*121.:
			occupied[key].queue_free()
			occupied.erase(key)
	if range_m>177.:return
	for key in cells:
		if occupied.has(key):continue
		var d=_distance(p,key)
		if d<12.*12.:_solid(key)
		elif d<87.*87.:contacts.append([d,key])
	contacts.sort_custom(func(a,b):return a[0]>b[0])

func contact(p:Vector2,force:bool):
	if not queued.is_empty():_collect()
	if force or last.distance_squared_to(p)>7.*7.:_plan(p)
	if contacts.is_empty() or last_frame==Engine.get_process_frames():return
	last_frame=Engine.get_process_frames()
	_solid(contacts.pop_back()[1])

func stop():
	for piece in pieces:
		piece.target=2
		_switch(piece)
	for body in occupied.values():body.queue_free()
	occupied.clear()
	contacts.clear()
	last=Vector2.INF
	last_frame=-1
