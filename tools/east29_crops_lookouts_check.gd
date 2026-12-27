extends "res://tools/east29_crops_stream_check.gd"
# Follow each route through the actual raised surface with a downward
# probe. A solid handrail or overlapping tree across the tread is a failure.
const Data=preload("res://assets/east29_fields/lookouts.res")
var w
var space
func _initialize():
	probe.call_deferred()

func query(p:Vector3,q:Vector3):
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(p,q))

func probe():
	w=Stage.new()
	root.add_child(w)
	w.setup()
	var crops=Crops.new(w)
	var forest=Canopy.new(w,crops)
	var locations=forest.views.sites
	var locations_data=Data.get_meta("stations")
	verify(locations.size()==6,"six mapped viewpoints")
	for id in locations:
		var view=locations[id]
		var site=locations_data[id]
		w.player.position=view.at
		for i in 32:forest.step(.061)
		await physics_frame
		await physics_frame
		space=w.root.get_world_3d().direct_space_state
		var above=view.at+Vector3.UP*1.64
		var deck=query(above,view.at-Vector3.UP*.106)
		verify(not deck.is_empty(),"ground "+view.name)
		if deck.is_empty():continue
		verify(deck.collider.name==view.name,"deck "+str(id))
		verify(absf(deck.position.y-view.at.y)<.028,"feet "+str(id))
		var horizon=query(above,above+above.direction_to(view.focus)*8.)
		verify(horizon.is_empty(),"clear view "+str(id))
		var spawn=PhysicsShapeQueryParameters3D.new()
		var capsule=CapsuleShape3D.new()
		capsule.radius=.335
		capsule.height=1.828
		spawn.shape=capsule
		spawn.transform=Transform3D(Basis.IDENTITY,view.at+Vector3.UP*.956)
		verify(space.intersect_shape(spawn,1).is_empty(),"spawn clear "+view.name)
		var facing=-Basis(Vector3.UP,view.face).z
		var landmark=view.focus as Vector3
		landmark.y=view.at.y
		verify(facing.dot(view.at.direction_to(landmark))>.999,"look direction "+view.name)
		var seat_eye=view.seat+Vector3.UP*1.387
		verify(query(seat_eye,seat_eye+seat_eye.direction_to(view.focus)*6.8).is_empty(),"seated view "+view.name)
		var chair=query(view.seat+Vector3.UP*1.211,view.seat-Vector3.UP*.129)
		verify(not chair.is_empty(),"bench "+view.name)
		if not chair.is_empty():verify(chair.position.y-view.seat.y<=.57,"seat level "+view.name)
		var nodes=site.way
		var clearance=1000.
		verify(nodes.size()>1,"path present "+view.name)
		var pitch=.0
		var trial=0
		for j in range(1,nodes.size()):
			var a:Vector3=nodes[j-1]
			var b:Vector3=nodes[j]
			var samples=ceili(a.distance_to(b)*4.77)
			var side=a.direction_to(b).cross(Vector3.UP).normalized()
			pitch=maxf(pitch,absf(a.direction_to(b).y))
			for t in samples:
				for sign_dir in [-1.,.0,1.]:
					var q=a.lerp(b,(t+.5)/samples)+side*sign_dir*.614
					var drop=query(q+Vector3.UP*.411,q-Vector3.UP*.141)
					verify(not drop.is_empty() and drop.collider==deck.collider,"walk "+view.name+" "+str(q))
					var gap=q.y-w.height(q.x,q.z)
					clearance=minf(clearance,gap)
					verify(gap>-.047,"surface "+view.name+" "+str(q))
					trial+=1
		print(id," ",view.use," ",trial," probes. Clear ",snappedf(clearance,.001)," m. Slope ",snappedf(rad_to_deg(asin(pitch)),.001)," degrees.")
	print("checks ",passed," ok, ",failed," failed")
	forest.stop()
	crops.stop()
	w.free()
	quit(1 if failed else 0)
