extends "res://tools/east29_traffic_runtime_test.gd"

var observed=0

func setup_stop(id):
	world.keys=[]
	if traffic.active:traffic.stop()
	near_post(id)
	tick(3)
	check(traffic.prompt().contains("Shift+E"),"advertise short wait")
	var run=traffic.flow
	for v in run.buses:
		if v.wait>.0 and v.station==id:run.locate(v,v.s+23.)
	world.keys=[KEY_SHIFT]
	check(traffic.interact(),"request")
	check(traffic.boarding.bus!=null,"queue")
	world.keys=[]
	return traffic.boarding.bus

func ride_in(bus):
	var arrival=false
	var amber=false
	var doors=false
	var d=0
	while d<162 and not traffic.active and traffic.boarding.bus:
		tick(1,.049)
		d+=1
		if bus.speed>.01:arrival=true
		if bus.speed>.01 and bus.lights==1:amber=true
		if bus.wait>.0 and bus.door<.91:doors=true
		check(bus.door<.021 or bus.speed<.004,"stationary")
	check(traffic.active and traffic.ride==bus and bus.door>.93,"actual entry")
	if arrival:
		observed+=1
		check(amber and doors,"arrival lamps and door animation")
	return d

func city():
	var bus=setup_stop(0)
	tick(2)
	check(traffic.prompt().contains("E 快速上车"),"repeat instruction")
	world.player.position+=Vector3.RIGHT*8.56
	tick()
	check(not traffic.boarding.bus and not traffic.active,"walk away")
	setup_stop(1)
	tick(2)
	traffic.key(KEY_E)
	check(traffic.active and not traffic.boarding.bus,"skip queue")
	traffic.key(KEY_E)
	for j in Stops.NAMES.size():
		bus=setup_stop(j)
		if bus:
			ride_in(bus)
			if not traffic.active:continue
			var at=traffic.boarding.point(traffic,bus)
			if at==null:
				check(false,"no exit")
				continue
			world.person=at
			var elsewhere=traffic.boarding.point(traffic,bus)
			check(elsewhere!=null and elsewhere.distance_to(at)>.78,"occupied curb")
			traffic.key(KEY_E)
			check(not traffic.active and traffic.platform()==j,"step to curb")
			check(world.player.position.distance_to(at)>.78,"clear of waiting people")
			world.person=Vector3.INF
		if not traffic.view.arrivals.has(j):tick(7)
		check(traffic.view.arrivals.has(j),"timetable")
		if traffic.view.arrivals.has(j):
			tick(13)
			check(traffic.view.arrivals[j].text!="","timetable text")
		for i in 171:
			tick(1,.064)
			if not bus or bus.wait<=.0 and bus.speed>.012:break
		if bus:check(bus.wait<=.0 and bus.merging>.0 and bus.lights==-1,"pull out")
	check(observed>=10,"seen approaches")

func rural():
	traffic._country()
	for line in [101,108,112,113]:
		var route=traffic.country.service(line)
		var id=0
		var stop=route.main.stops[id]
		world.player.position=Vector3(stop.p.x,stop.height+.19,stop.p.y)
		tick(4)
		world.keys=[KEY_SHIFT]
		traffic.interact()
		world.keys=[]
		if traffic.boarding.bus:ride_in(traffic.boarding.bus)
		check(traffic.active and traffic.ride.corridor==line,"regional approach "+str(line))
		traffic.key(KEY_E)
		check(not traffic.active and traffic._rural_stop()!=null,"regional curb")
		traffic.stop()

func occupied():
	var run=traffic.flow
	var sample=run.main.sample(run.main.platforms[5])
	var car=traffic.cars[0]
	car.parked(Vector3(sample.x,Plan.BASE,sample.y),-sample.z-PI*.5)
	near_post(5)
	tick(4)
	var before=world.warn
	check(traffic.interact() and not traffic.active,"occupied bay")
	check(world.warn>before,"driver receives reason")
	world.keys=[KEY_SHIFT]
	check(traffic.interact() and not traffic.boarding.bus,"hold on occupied bay")
	world.keys=[]
	near_post(4)
	tick(4)
	traffic.interact()
	check(traffic.active,"other bay")
	traffic.selected=5
	traffic.key(KEY_R)
	check(traffic.active and traffic.ride.station==4,"skip protected when blocked")
	car.reset()
	traffic.key(KEY_R)
	check(not traffic.active and traffic.platform()==5,"freed bay")

func old_stages():
	var run=traffic.flow
	for id in run.main.platforms.size():
		var before=Flow.Path.PRIOR_STOPS[id]
		var leg=fposmod(before-Flow.Path.PRIOR_STOPS[id-1],Flow.Path.PRIOR_LENGTH)
		var current=run.main.platforms[id]
		var length=fposmod(current-run.main.platforms[id-1],run.main.length)
		for part in [.01,.43,.993]:
			var old=fposmod(before-leg*part,Flow.Path.PRIOR_LENGTH)
			var migrated=run.main.chainage({"s":old,"station":id})
			var now=fposmod(current-length*part,run.main.length)
			check(absf(now-migrated)<.0001,"legacy location")
			check(run.main.next_station(migrated)==id,"legacy station")
		check(run.main.chainage({"s":before,"station":id,"wait":4.55})==current,"legacy alignment")
	traffic._country()
	var old=traffic.country.service(108)
	var stops=[]
	for i in old.main.stops.size():
		if old.main.stops[i].site!=142:stops.append(i)
	for i in stops.size():
		var id=stops[i]
		var v=old.resume_bus(id,old.first)
		var data={"line":108,"s":v.s,"station":i,"serial":v.serial,"wait":v.wait,
			"origin":posmod(i-1,stops.size()),"stop":posmod(i+1,stops.size())}
		var migrated=old.migrate(data,v)
		check(migrated.station==id and migrated.stop==stops[(i+1)%stops.size()] and migrated.origin==stops[i-1],"legacy mountain service direction")
		check(data.station==i,"legacy input unchanged")
		if old.main.stops[(id+1)%old.main.stops.size()].site==142:
			data.wait=.0
			data.station=i+1
			v=old.restore_phase(v.s+2.,v.serial)
			var in_motion=old.migrate(data,v)
			check(in_motion.station==id+1 and in_motion.stop==id+2,"new intermediate station keeps destination")
			data.stages=old.main.stops.size()
			check(old.migrate(data,v).stop==i+1,"current save unaffected")

func signs():
	var scene=traffic.view.repeaters
	var arr=scene.corners[0].mesh.surface_get_arrays(0)
	var tags=arr[Mesh.ARRAY_TEX_UV]
	var coordinates=arr[Mesh.ARRAY_TEX_UV2]
	var positions=arr[Mesh.ARRAY_VERTEX]
	for code in [108,109]:
		var leds=0
		for index in tags.size():
			if roundi(tags[index].x)!=code:continue
			leds+=1
			var local=coordinates[index]
			check(local.is_finite() and local.x>=.0 and local.x<=1. and local.y>=.0 and local.y<=1.,"LED panel UV")
			check((positions[index].x>.0)==(local.x>.5),"LED legibility")
			check((positions[index].y>(2.532 if code==108 else 2.177))==(local.y>.5),"LED orientation")
		check(leds==4,"four corners per display")
	for i in [-3,0,3]:
		for j in [-3,0,3]:
			world.player.position=Plan.node(i,j)
			world.night=.816
			world.wet=.438
			tick(7)
			var marks=traffic.view.repeaters
			check(marks.group.visible and marks.corners.size()==4,"four posts")
			check(marks.mm.visible_instance_count<=marks.LIMIT,"batched lights")
			check(marks.feet.collision_layer==1 and marks.stems.size()==4,"post colliders")
			# This test moves between junctions in a single engine frame.
			marks.feet.force_update_transform()
			for k in marks.corners.size():
				var item=marks.corners[k]
				var q=item.global_position
				var h=q+Vector3.UP*1.214
				var test=PhysicsRayQueryParameters3D.create(h-Vector3.RIGHT*.53,h+Vector3.RIGHT*.53,1)
				var hit=world.get_world_3d().direct_space_state.intersect_ray(test)
				check(not hit.is_empty() and hit.collider==marks.feet,"physical stem")
				check(Vector2(q.x,q.z).distance_to(Plan.grid(i,j))<15.6,"crossing")
				check(Plan.closest(q)>.74,"safe curb")
				var facing=Vector3.FORWARD.rotated(Vector3.UP,item.rotation.y)
				check(facing.dot(q-world.player.position)>8.31,"opposing face")
	world.night=.0
	world.wet=.0
	tick()
	check(not traffic.view.repeaters.sheet.visible,"daylight cull")
	world.player.position+=Vector3.RIGHT*71.
	tick()
	check(scene.group.visible and scene.feet.collision_layer==0,"distant stem collision off")
	world.player.position-=Vector3.RIGHT*71.
	tick()
	check(scene.feet.collision_layer==1,"near stem re-enabled")
	scene.hide()
	check(not scene.group.visible and scene.feet.collision_layer==0,"no invisible post")

func run():
	root.add_child(world)
	traffic=Traffic.new(world)
	city()
	occupied()
	old_stages()
	signs()
	rural()
	print("Boarding ",count," checks, ",fail," failures, ",observed," approaches")
	traffic.stop()
	world.free()
	traffic=null
	quit(0 if not fail else 1)
