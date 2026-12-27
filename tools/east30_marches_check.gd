extends "res://tools/east29_crops_stream_check.gd"
# CPU-only integration probe. The world and player save are never loaded.
const Marches=preload("res://scripts/east30_marches.gd")

class RangeLand extends Land:
	var marches
	var geo=StaticBody3D.new()
	var root
	var tile_meshes=[PlaneMesh.new(),PlaneMesh.new(),PlaneMesh.new()]
	var ground=ShaderMaterial.new()
	var g
	var night=.0
	func collision(samples:PackedFloat32Array,size:Vector2i,origin:Vector2,meters:float):
		var shape=HeightMapShape3D.new()
		shape.map_width=size.x
		shape.map_depth=size.y
		shape.map_data=samples
		var body=CollisionShape3D.new()
		body.shape=shape
		body.scale=Vector3.ONE*meters
		var mid=origin+Vector2(size-Vector2i.ONE)*meters*.5
		body.position=Vector3(mid.x,0.,mid.y)
		geo.add_child(body)
		return body

class RidgeStage extends Node:
	var root=Node3D.new()
	var trees=Wood.new()
	var land=RangeLand.new()
	var player=Node3D.new()
	var g={"fast":false,"player":player}
	func height(x,z):
		if z< -1024.:return land.marches.height(x,z)
		return land.east.height(x,z)
	func setup():
		add_child(root)
		add_child(player)
		root.add_child(land.geo)
		land.root=root
		land.g=g
		land.ground.shader=land.east.ground.shader
		land.marches=Marches.new(land)
		land.marches.build(land)

func _initialize():
	probe.call_deferred()

func _bounds(land):
	var q=land.marches
	var f=FileAccess.open("res://assets/highroad/cordillera.land",FileAccess.READ)
	var worst=.0
	for i in q.ROWS:
		f.seek((i*2049+2048)*4)
		worst=maxf(worst,absf(q.height(4096.,i*4.-4096.)-f.get_float()))
	for i in q.STRIDE:
		var x=4096.+4.*i
		worst=maxf(worst,absf(q.height(x,-1024.)-land.east.data[int(x*.25)]*4.))
	print("Max join error ",worst," m")
	verify(worst<.01,"survey joins")
	verify(q.pads.size()==8,"seven towns and western border")
	for pad in q.pads:
		for i in range(-3,4):
			for j in range(-3,4):
				var h=q.height(pad[0]+pad[2]*i/3.,pad[1]+pad[3]*j/3.)
				verify(absf(h-pad[4])<.01,"level footing "+str(pad))
	verify(q.water_at(9872.,-1516.)>180.,"western lake")
	verify(q.water_at(10016.,-2096.)==-8.,"dry town")
	var total=0
	var max_slope=.0
	var max_error=.0
	for route in q.routes.values():
		var last=route.line[0]
		for at in route.line:
			var distance_m=Vector2(at.x-last.x,at.z-last.z).length()
			total+=distance_m
			if distance_m>.01:max_slope=maxf(max_slope,absf(last.y-at.y)/distance_m)
			max_error=maxf(max_error,absf(q.height(at.x,at.z)-at.y))
			verify(q.trail(at.x,at.z)<3.1,"road shoulder")
			last=at
	verify(max_slope<.135,"road gradient")
	verify(max_error<.066,"road profile")
	print("Road arcs ",total," max slope ",max_slope," profile error ",max_error)

func _crossings(land):
	var q=land.marches
	var space=q.root.get_world_3d().direct_space_state
	var worst=.0
	var rays=0
	for i in q.spans.size():
		var s=q.spans[i]
		var half=q.bridges[i][7]*.5
		for j in int(s[3]):
			var station=j+.371
			var p=s[0]+s[2]*station
			var y=q.arch(i,station/s[3])
			var axis=Vector3(s[2].y,0.,-s[2].x)
			var at=Vector3(p.x,y,p.y)
			var ground=q.height(p.x,p.y)
			verify(y>=ground-.062,"bridge floor "+str(i)+" "+str(j))
			verify(absf(q.deck(at,ground)-y)<.062,"deck height")
			if ground<y-3.:
				var under=at-Vector3.UP*3.
				verify(q.deck(under,ground)==ground,"underpass")
			for side in [-1.,.0,1.]:
				var car=at+axis*side*3.67
				var query=PhysicsRayQueryParameters3D.create(car+Vector3.UP*.52,car-Vector3.UP*.53)
				query.hit_back_faces=false
				var hit=space.intersect_ray(query)
				verify(not hit.is_empty(),"carriageway "+str(car))
				if not hit.is_empty():
					worst=maxf(worst,absf(hit.position.y-y))
					verify(hit.normal.y>.978,"traversable tarmac")
				rays+=1
				if side!=.0 and j%5==1:
					var eye=at+Vector3.UP*1.097
					var wall=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,eye+axis*side*(half+.3)))
					verify(not wall.is_empty(),"continuous crash barrier")
					rays+=1
	verify(worst<.012,"bridge shape agreement")
	print(rays," deck and rail rays, max vertical error ",worst," m")

func _verges(q):
	var clearance=INF
	var segments=0
	for record in q.verges.cells.values():
		var facets=record[2]
		for i in range(0,facets.size(),6):
			var point=record[0]+(facets[i]+facets[i+1])*.5
			var u=(point.x-4096.)*.25
			var v=(point.z+4096.)*.25
			var key=int(u)+int(v)*q.STRIDE
			var a=lerpf(q.track[key],q.track[key+1],u-int(u))
			var b=lerpf(q.track[key+q.STRIDE],q.track[key+q.STRIDE+1],u-int(u))
			var distance_m=.25*lerpf(a,b,v-int(v))
			verify(distance_m>4.89,"guardrail clear of traffic "+str(point))
			clearance=minf(clearance,distance_m)
			segments+=1
	verify(segments>400,"mountain barriers")
	print(segments," roadside sections, smallest road clearance ",clearance," m")

func _stream(stage):
	var q=stage.land.marches
	var field=Crops.new(stage)
	var woods=Canopy.new(stage,field)
	verify(woods.loaded and woods.uplands!=null,"Marches forest loaded")
	verify(woods.count>740000,"both countries")
	verify(woods.scarps.count>2600,"both geology surveys")
	verify(woods.margins.total>24500,"riparian bands")
	var frames=0
	var timing=PackedInt32Array()
	var peak=0
	var max_grass=0
	for name in q.routes:
		var road=q.routes[name]
		stage.g.fast=name in ["pass","bells"]
		woods.prime(road.line[0])
		for p in road.line:
			var start=Time.get_ticks_usec()
			stage.player.position=p
			var xz=Vector2(p.x,p.z)
			q.contact(stage.land,xz)
			q.step(.05)
			woods.step(.05)
			timing.append(Time.get_ticks_usec()-start)
			var key=Vector2i((xz/256.).floor())
			verify(q.floor_pages.has(key),"immediate contact "+str(key))
			var cell=Vector2i((xz/64.).floor())
			if woods.cells.has(cell):verify(woods.live.has(cell),"near grove "+str(cell))
			verify(woods.live.size()<49 and woods.uplands.tiles.size()<60,"pool bound")
			peak=maxi(peak,woods.resident)
			max_grass=maxi(max_grass,woods.uplands.count)
			frames+=1
			if frames%24==0:await process_frame
		await process_frame
	verify(q.resident_peak<=36,"physics bound")
	stage.player.position=Vector3(10016.,183.71,-1944.)
	woods.prime(stage.player.position)
	for j in 13:
		woods.margins.last=-1
		woods.step(.05)
	verify(not woods.margins.active.is_empty(),"loaded shoreline vegetation")
	woods.stop()
	q.stop()
	verify(q.floor_pages.is_empty() and q.ahead.is_empty(),"release floor")
	verify(woods.uplands.count==0 and woods.live.is_empty() and woods.scarps.shells==0,"release flora")
	verify(woods.margins.active.is_empty() and q.verges.live.is_empty(),"release roadside and streambanks")
	timing.sort()
	print(frames," ticks, peak ",q.resident_peak," physics patches, ",peak," near trunks, ",max_grass," plants, released ",q.released," tiles")
	print("Step p50/p95/p99/max us ",timing[frames/2]," / ",timing[int(.95*frames)]," / ",timing[int(.99*frames)]," / ",timing[-1])

func probe():
	var stage=RidgeStage.new()
	root.add_child(stage)
	var before=Time.get_ticks_usec()
	stage.setup()
	var land=stage.land
	print("Range assembly ",(Time.get_ticks_usec()-before)*.001," ms, ",land.marches.tiles.size()," patches")
	_bounds(land)
	_verges(land.marches)
	await physics_frame
	await physics_frame
	_crossings(land)
	if not "short" in OS.get_cmdline_user_args():await _stream(stage)
	print("Mountain survey checks ",passed," passed, ",failed," failed")
	stage.free()
	quit(1 if failed else 0)
