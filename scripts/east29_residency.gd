extends "res://scripts/east29_buildings.gd"
const StreamJobs=preload("res://scripts/stream_jobs.gd")
# Parcel colliders, homes and the low skyline are stable. Detailed facades,
# interiors and typography have a smaller movable working set. A pending
# queue is discarded on teleport so obsolete loads cannot steal the frame.
const Stream=preload("res://scripts/east29_stream.gd")
var facades=Stream.new()
var interiors=Stream.new()
var entries={}
var occupied={}
var removed=0
var waiting_meshes={}

func place(kind:String,center:Vector3,yaw:float=0.,variant:int=0,shop_name:String="")->Node3D:
	if kind=="home":return super.place(kind,center,yaw,variant,shop_name)
	if closed or not _data().BOXES.has(kind):return null
	var tr=Transform3D(Basis(Vector3.UP,yaw),center)
	var id=_register(kind,tr,variant)
	var node=StaticBody3D.new()
	node.name=kind+"_"+str(id)
	node.transform=tr
	node.set_meta("east_lot",id)
	node.set_meta("east_kind",kind)
	node.set_meta("east_variant",variant)
	space.add_child(node)
	records[id].node=node
	var prefix=_prefix(kind,variant)
	_physical(node,kind,prefix)
	var p=Vector2(center.x,center.z)
	var lot={"id":id,"prefix":prefix,"tag":shop_name,"variant":variant,"kind":kind,"node":node,"p":p}
	var reach=_mid_range(kind)+87.
	entries[2*id]=facades.add([lot,false],p,p,reach)
	entries[2*id+1]=interiors.add([lot,true],p,p,215.)
	return node

func prefetch(stream,near:bool):
	# A shop model can be shared by dozens of parcels. Request just its
	# first copy on the loader thread and leave later instances in cache.
	for row in stream.backlog:
		var key=row.row[0].prefix+("_near" if near else "_mid")
		if meshes.has(key) or waiting_meshes.has(key):continue
		var path=DIR+key+".res"
		if StreamJobs.request(path,"Mesh")==OK:waiting_meshes[key]=path

func _mesh(key:String):
	if waiting_meshes.has(key):
		meshes[key]=StreamJobs.take(waiting_meshes[key])
		waiting_meshes.erase(key)
	return super._mesh(key)

func resident(row):
	var key=row[0].prefix+("_near" if row[1] else "_mid")
	if not waiting_meshes.has(key):return true
	return ResourceLoader.load_threaded_get_status(waiting_meshes[key])!=ResourceLoader.THREAD_LOAD_IN_PROGRESS

func attach(row):
	var lot=row[0]
	if not is_instance_valid(lot.node) or not records.has(lot.id):return
	var near=row[1]
	var container=Node3D.new()
	container.name="Interior" if near else "Frontage"
	container.set_meta("east_kind",lot.kind)
	var mesh_id=lot.prefix+("_near" if near else "_mid")
	var radius=_near_range(lot.kind) if near else _mid_range(lot.kind)
	_detail(container,mesh_id,radius,near)
	if near:
		_caption(container,_data().SITES[lot.kind],lot.tag if not lot.tag.is_empty() else default_name(lot.kind,lot.variant))
		if lot.kind in ["farm","courtyard"]:_house_text(container,lot.kind,lot.variant,lot.tag)
	lot.node.add_child(container)
	var code=lot.id*2+int(near)
	var keep=296. if near else radius+185.
	occupied[code]=[container,lot.p,keep*keep]

func retire(p:Vector2):
	for code in occupied.keys():
		var data=occupied[code]
		if data[1].distance_squared_to(p)<=data[2]:continue
		if is_instance_valid(data[0]):data[0].queue_free()
		occupied.erase(code)
		entries[code].done=false
		removed+=1

func stream_at(place_at:Vector3,immediate:float=-1.):
	var p=Vector2(place_at.x,place_at.z)
	var force=immediate>=.0
	if facades.focus(p,force):
		retire(p)
		interiors.focus(p,true)
		prefetch(facades,false)
		prefetch(interiors,true)
	facades.step(attach,746,immediate,resident)
	interiors.step(attach,678,immediate,resident)

func sleep():
	facades.clear()
	interiors.clear()
	retire(Vector2.INF)
