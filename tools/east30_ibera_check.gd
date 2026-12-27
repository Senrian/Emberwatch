extends "res://tools/east30_marches_check.gd"
# Local CPU validation uses just the surveys and test fixtures. No save,
# world tree, user input, browser or personal settings are opened.
const Coast=preload("res://scripts/east30_ibera.gd")
const CENTER=Vector3(-3631.,-3.752,6078.)

class CoveLand extends RangeLand:
	var ibera

class Cove extends Node:
	var root=Node3D.new()
	var trees=Wood.new()
	var land=CoveLand.new()
	var player=Node3D.new()
	var g={"fast":false,"player":player}
	func height(x,z):
		if x<.0:return land.ibera.height(x,z)
		return land.east.height(x,z)
	func setup():
		add_child(root)
		add_child(player)
		root.add_child(land.geo)
		land.root=root
		land.g=g
		land.ground.shader=land.east.ground.shader
		land.ibera=Coast.new(land)
		land.ibera.build(land)

func _bounds(land):
	var q=land.ibera
	var f=FileAccess.open("res://assets/highroad/cordillera.land",FileAccess.READ)
	f.seek(2048*2049*4)
	var worst=.0
	for i in q.STRIDE:worst=maxf(worst,absf(q.height(-4096.+4.*i,4096.)-f.get_float()))
	f.close()
	for j in q.ROWS:
		worst=maxf(worst,absf(q.height(.0,4096.+4.*j)-land.east.data[(1280+j)*land.east.STRIDE]*4.))
	verify(worst<.001,"north and east contacts")
	for pad in q.pads:
		for i in range(-3,4):
			for j in range(-3,4):
				var h=q.height(pad[0]+pad[2]*i/3.,pad[1]+pad[3]*j/3.)
				verify(absf(h-pad[4])<.012,"level footing "+str(pad))
	verify(absf(q.water_at(-1776.,5384.)-5.)<.6,"oasis")
	verify(absf(q.height(-2936.,4780.)+8.)<.02,"ferry wet end")
	verify(absf(q.height(-2936.,4812.)-2.)<.02,"ferry dry end")
	verify(absf(q.height(-560.,6128.)+8.)<.02,"east pier")
	verify(absf(q.height(-1112.,6608.)-2.6)<.02,"small airport")
	for j in range(-63,64,3):
		for i in range(-579,580,13):
			var h=q.height(-1112.+i,6608.+j)
			if absi(j)<27 and absi(i)<225:verify(absf(h-2.6)<.017,"runway")
			else:verify(h<24.1,"approach height")
	var total=.0
	var rise=.0
	var gap=.0
	for road in q.routes.values():
		var last=road.line[0]
		for p in road.line:
			var length=Vector2(p.x-last.x,p.z-last.z).length()
			total+=length
			if length>.001:rise=maxf(rise,absf(p.y-last.y)/length)
			gap=maxf(gap,absf(q.height(p.x,p.z)-p.y))
			verify(q.trail(p.x,p.z)<3.1,"road line")
			last=p
	verify(rise<.133 and gap<.059,"driveable road")
	print("Contact seam ",worst," m, paved road ",total," m, highest grade ",rise,", max profile error ",gap)

func _verges(q):
	var min_gap=INF
	var count=0
	for row in q.verges.cells.values():
		for j in range(0,row[2].size(),6):
			var p=row[0]+(row[2][j]+row[2][j+1])*.5
			var u=(p.x+4096.)*.25
			var v=(p.z-4096.)*.25
			var k=int(u)+q.STRIDE*int(v)
			var a=lerpf(q.track[k],q.track[k+1],u-int(u))
			var b=lerpf(q.track[k+q.STRIDE],q.track[k+q.STRIDE+1],u-int(u))
			var gap=.25*lerpf(a,b,v-int(v))
			verify(gap>4.89,"free driving envelope "+str(p))
			min_gap=minf(min_gap,gap)
			var xz=Vector2(p.x,p.z)
			for bay in [Vector2(-994.,6520.),Vector2(-994.,6492.),Vector2(-1543.,5158.)]:
				verify(xz.distance_to(bay)>8.6,"boarding bay "+str(p))
			count+=1
	print(count," verge sections, road clearance ",min_gap)

func _paths(land):
	var q=land.ibera
	var space=q.root.get_world_3d().direct_space_state
	var worst=.0
	var closest=INF
	for key in q.trails:
		var path=q.trails[key]
		var last=Vector2.INF
		var count=0
		for j in path.size()-1:
			var row=path[j]
			var next=path[j+1]
			var a=Vector3(row[0],row[1],row[2])
			var b=Vector3(next[0],next[1],next[2])
			var p=a.lerp(b,.5)
			var xz=Vector2(p.x,p.z)
			if xz.distance_squared_to(last)>77.*77.:
				q.contact(land,xz,true)
				last=xz
				await physics_frame
				await physics_frame
			var ground=q.height(p.x,p.z)
			var floor_y=q.deck(p,ground)
			verify(floor_y>=ground-.001,"walk above ground")
			var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.443,p-Vector3.UP*.781)
			var hit=space.intersect_ray(ray)
			verify(not hit.is_empty(),"footfall "+str(p))
			if not hit.is_empty():
				var delta=absf(hit.position.y-p.y)
				var normal=hit.normal.y
				worst=maxf(worst,delta)
				closest=minf(closest,normal)
				verify(delta<.287,"walk fit at "+str(p)+" "+str(delta))
				verify(normal>.667,"walk incline "+str(p)+" "+str(normal))
			if row[3]+next[3]>.5:verify(absf(p.y-floor_y)<.243,"stair datum")
			count+=1
		print(key," footfalls ",count)
	print("Path agreement ",worst," m; steepest normal ",closest)
	q.contact(land,Vector2(CENTER.x,CENTER.z),true)
	for j in 125:
		q.contact(land,Vector2(CENTER.x,CENTER.z))
		if q.coast.contacts.is_empty() and q.coast.queued.is_empty():break
		await process_frame
	await physics_frame
	await physics_frame
	var opening=PhysicsRayQueryParameters3D.create(CENTER+Vector3.UP*.3,CENTER+Vector3.UP*37.)
	verify(space.intersect_ray(opening).is_empty(),"salvage receives daylight")
	var ceiling=space.intersect_ray(PhysicsRayQueryParameters3D.create(q.ENTRANCE+Vector3.UP,q.ENTRANCE+Vector3.UP*24.))
	verify(not ceiling.is_empty() and ceiling.position.y>6.,"dry entry overhang")
	for i in 20:
		var eye=CENTER+Vector3.UP*1.07
		var dir=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/20.)
		verify(space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,eye+dir*3.37)).is_empty(),"salvage clearance")
	print("Rock room ",q.coast.count," contact patches; slowest ",q.coast.builds_us," µs")
	await _sightline(q,space)

func _sightline(q,space):
	var origin=Vector3(-3657.33,-2.52,6080.)
	var aim=Vector3(-3788.,-2.68,6059.9)
	for j in 119:
		q.coast.contact(Vector2(origin.x,origin.z),j==0)
		if q.coast.contacts.is_empty() and q.coast.queued.is_empty():break
		await process_frame
	await physics_frame
	var lamp=Vector2(origin.x,origin.z)
	var finish=Vector2(aim.x,aim.z)
	verify(q.wrack.size()>5000,"intertidal deposits")
	var least=INF
	for j in range(0,q.wrack.size(),10):
		var point=Vector2(q.wrack[j+1],q.wrack[j+3])
		var delta=point.distance_to(Geometry2D.get_closest_point_to_segment(point,lamp,finish))
		least=minf(least,delta)
		verify(delta>2.96,"sightline clearance")
		verify(q.trail_room(point,2.1),"timber and walking clearance")
	for i in range(-1,2):
		for j in range(-1,2):
			var n=Vector3(.0,.24*i,.47*j)
			verify(space.intersect_ray(PhysicsRayQueryParameters3D.create(origin+n,aim+n)).is_empty(),"lamp through arch")
	var birds=preload("res://scripts/east29_crops_flights.gd").new({},true)
	birds.active=242
	for i in birds.COUNT:
		var last=birds.flight(i,.0)
		for j in range(1,711):
			var p=birds.flight(i,j*.121)
			verify(space.intersect_ray(PhysicsRayQueryParameters3D.create(last,p)).is_empty(),"tern clearance")
			verify(p.y>3.8,"above signal")
			last=p
	print("Cove ",q.wrack.size()/10," deposits, aiming clearance ",least," m")

func _stream(stage):
	var q=stage.land.ibera
	var fields=Crops.new(stage)
	var woods=Canopy.new(stage,fields)
	verify(woods.loaded and woods.headlands!=null and woods.western.size()==5,"headland flora")
	verify(woods.estuaries.total>10000,"riparian register")
	verify(q.terraces and q.terraces.counters.vines>=2000,"hillside vineyard")
	var hits=0
	for name in ["stonepine","corkoak","olive","cypress","phoenix"]:
		fields.center=Vector3(-1984.,95.,4936.)
		var at=fields.center+Vector3(41.+7.*hits,.0,51.)
		verify(fields.plants.tree(fields,name,at,.1,.91,{}),"tree "+name)
		hits+=1
	fields.emit("CoastTreeProbe")
	var frames=0
	var near=0
	var grass=0
	var timing=PackedInt32Array()
	for name in q.routes:
		var line=q.routes[name].line
		stage.g.fast=name=="port"
		woods.prime(line[0])
		for p in line:
			var start=Time.get_ticks_usec()
			stage.player.position=p
			var xz=Vector2(p.x,p.z)
			q.contact(stage.land,xz)
			q.step(.05)
			woods.step(.05)
			timing.append(Time.get_ticks_usec()-start)
			var key=Vector2i((xz/256.).floor())
			verify(q.floor_pages.has(key),"contact "+str(key))
			var cell=Vector2i((xz/64.).floor())
			if woods.cells.has(cell):verify(woods.live.has(cell),"stem collision "+str(cell))
			verify(woods.live.size()<49 and woods.headlands.tiles.size()<60,"bounded flora")
			near=maxi(near,woods.resident)
			grass=maxi(grass,woods.headlands.count)
			frames+=1
			if frames%24==0:await process_frame
		await process_frame
	verify(q.resident_peak<=36,"floor count")
	stage.player.position=Vector3(-1543.,62.68,5158.)
	woods.prime(stage.player.position)
	for i in 14:
		woods.estuaries.last=-1
		woods.step(.05)
	verify(not woods.estuaries.active.is_empty(),"active reeds")
	woods.stop()
	q.stop()
	verify(woods.live.is_empty() and woods.estuaries.active.is_empty() and woods.headlands.tiles.is_empty(),"release greenery")
	verify(q.terraces.live.is_empty() and q.coast.occupied.is_empty() and q.verges.live.is_empty(),"release structures")
	timing.sort()
	print(frames," ticks; peak near trunks ",near,", cover ",grass,", physics patches ",q.resident_peak)
	print("Step p50/p95/p99/max us ",timing[frames/2]," / ",timing[int(.95*frames)]," / ",timing[int(.99*frames)]," / ",timing[-1])

func probe():
	var stage=Cove.new()
	root.add_child(stage)
	var before=Time.get_ticks_usec()
	stage.setup()
	var land=stage.land
	print("Coast assembly ",(Time.get_ticks_usec()-before)*.001," ms, ",land.ibera.tiles.size()," patches")
	_bounds(land)
	_verges(land.ibera)
	await physics_frame
	await physics_frame
	_crossings({"marches":land.ibera})
	await _paths(land)
	if not "short" in OS.get_cmdline_user_args():await _stream(stage)
	print("Coastal survey checks ",passed," passed, ",failed," failed")
	stage.free()
	quit(1 if failed else 0)
