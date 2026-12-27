extends "res://tools/east29_crops_stream_check.gd"
# Verify the physical fixtures against the same survey used by the game.
# Tests all formations, both ridge mesh and fitted faces, with no player.
const Rocks=preload("res://scripts/east29_crops_scarps.gd")
const GroundCover=preload("res://scripts/east29_crops_shores.gd")

func _initialize():
	probe.call_deferred()

func probe():
	var w=Stage.new()
	root.add_child(w)
	w.setup()
	var f=Crops.new(w)
	var shade=ImageTexture.create_from_image(Image.create_empty(4,4,false,Image.FORMAT_RG8))
	var start=Time.get_ticks_usec()
	var cliffs=Rocks.new(w,f,w.root,shade)
	for shelf in cliffs.groups.values():
		cliffs._solid(shelf)
		cliffs._show(shelf)
	for key in cliffs.panels:cliffs._panel(key)
	print("Geology init ",.001*(Time.get_ticks_usec()-start)," ms, ",cliffs.count," forms, ",cliffs.tiles," groups, ",cliffs.batches," draws retained")
	await physics_frame
	await physics_frame
	var space=w.root.get_world_3d().direct_space_state
	var regions=GroundCover.service_zones()
	for pad in w.land.east.pads:
		var half=Vector2(pad[2],pad[3])
		regions.append(Rect2(Vector2(pad[0],pad[1])-half,2.*half).grow(5.))
	for span in w.land.east.spans:regions.append(span[4].grow(2.71))
	var rays=0
	var hits=0
	var slopes=0
	var min_height=INF
	var min_shoulder=INF
	var high=0.
	var count=0
	for node in cliffs.ridges.get_children():
		if node is MultiMeshInstance3D:continue
		if not node is StaticBody3D:continue
		for id in node.get_shape_owners():
			var tr=node.global_transform*node.shape_owner_get_transform(id)
			var collider=node.shape_owner_get_shape(id,0)
			var shaped=true
			for model in cliffs.MODELS:
				if collider==model.get_meta("hull"):
					shaped=false
					break
			verify(collider is ConcavePolygonShape3D,"triangle collider")
			var samples=collider.get_faces()
			var step=113
			if shaped:
				step=37
				slopes+=1
			else:
				count+=1
				var q=tr.origin
				var half=tr.basis.x.length()*46.
				var result=space.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*half,q-Vector3.UP*(half+22.)))
				rays+=1
				if not result.is_empty():
					hits+=1
					high=maxf(high,result.position.y-w.height(q.x,q.z))
			for i in range(0,samples.size(),step):
				var q=tr*samples[i]
				var pos=Vector2(q.x,q.z)
				var dist=w.land.east.trail(q.x,q.z)
				var terrain=w.height(q.x,q.z)
				min_height=minf(min_height,terrain)
				min_shoulder=minf(min_shoulder,dist)
				if dist<8.:verify(false,"lane "+str(pos))
				if terrain< -5.:verify(false,"boat "+str(pos))
				for box in regions:
					if box.has_point(pos):verify(false,"protected "+str(pos))
	print("Raised formations ",count,". Fitted ledges ",slopes,". Rays hit ",hits," of ",rays,". Max above grade ",high,". Min grade ",min_height,", road ",min_shoulder)
	verify(count==cliffs.count,"collision count")
	verify(rays>100 and hits>=rays*.997,"center rays")
	verify(slopes==cliffs.panels.size() and slopes>=8,"cut slopes")
	var triangles=0
	for row in cliffs.banks.get_meta("fitted"):
		triangles+=row[1].surface_get_array_index_len(0)/3
	var packed=0
	for row in cliffs.panels.values():
		packed+=row[0]/36
	verify(triangles==packed,"all visible triangles have collision")
	print("checks ",passed," ok, ",failed," failed")
	w.free()
	quit(1 if failed else 0)
