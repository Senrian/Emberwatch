extends "res://scripts/relay_check.gd"
var job
var field
var origin

func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	w.travel(2)
	relay=w.relay
	job=w.rescue
	field=w.threat
	o=w.outpost
	await frames(4)
	g.set_physics_process(false)
	await verify_job()
	await verify_pressure()
	await verify_ambush()
	await verify_forest()
	verify_rain()
	print("RECOVERY_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)

func counter(i):
	w.travel(i)
	await approach(i,0)
	relay.step(.05)
	key(KEY_J)
	ok(g.page=="ledger","at counter "+str(i))

func visit():
	var dest=job.point+Vector3(0,0,2.19).rotated(Vector3.UP,job.yaw)
	dest.y=w.height(dest.x,dest.z)+.12
	place(dest)
	g.yaw=job.yaw
	g.pitch=-.29
	g.update_cam()
	relay.step(.1)
	job.step(.01)
	if not job.close():
		var delta=job.point+Vector3.UP*.94-g.cam.global_position
		print("RECEIVER SIGHT ",job.point," ",g.cam.global_position," ",job.rig," ",g.ray(g.cam.global_position,delta.normalized(),delta.length()))

func verify_job():
	for id in relay.desks:
		var p=job.survey(id)
		ok(p.is_finite() and not relay.safe(p,29.) and w.land.slope(p.x,p.z).y>.93,"dry field site "+str(id))
	await counter(2)
	key(KEY_5)
	ok(job.host==2 and job.kind==0 and g.page=="","new dispatch")
	origin=job.point
	key(KEY_M)
	key(KEY_J)
	await frames(3)
	ok(job.chart and job.destination()==origin and not job.can_return(),"route points to device")
	ok(g.hud.active.has("wild_job") and not g.hud.active.has("wild_return"),"chart without early return")
	key(KEY_J)
	await frames(2)
	ok(not job.chart and g.hud.active.has("wild_job"),"atlas links to local chart")
	key(KEY_M)
	g.save()
	g.reset_game("range_load")
	ok(job.point==origin and job.host==2 and is_instance_valid(job.rig),"recover assignment")
	visit()
	ok(job.close() and g.swarm.live.size()>=1,"reachable receiver and guards")
	g.camp.d.pack[9]=0
	var window=job.tolerance()
	g.camp.d.pack[9]=1
	ok(job.tolerance()>window,"pliers assist calibration")
	job.clock=0.
	key(KEY_E)
	job.step(.02)
	ok(job.seals==0 and job.missed and not job.noisy,"mistimed tap is retryable")
	for i in 3:
		job.step(.5)
		job.clock=job.goal()/(.64+job.seals*.061)
		key(KEY_E)
		job.step(.03)
		ok(job.seals==i+1,"tap "+str(i+1))
		if i==1:
			g.reset_game("range_load")
			visit()
			ok(job.seals==2,"dial progress after reload")
	ok(job.ready and not job.noisy and job.tray.opened,"quiet success")
	ok(job.tray.item.name=="FieldRecording","recoverable tape in bay")
	var receiver=job.rig
	var part=job.tray.item
	key(KEY_E)
	ok(job.taken and job.rig==receiver and not job.tray.item and not job.beacon.visible,"take only the parcel")
	ok(not job.interact() and not job.close(),"no repeat pickup")
	await frames(42)
	ok(not is_instance_valid(part) and is_instance_valid(receiver),"pickup motion leaves equipment in place")
	g.reset_game("range_load")
	ok(job.taken and job.host==2 and is_instance_valid(job.rig) and not job.tray.item and not job.beacon.visible,"persist pickup")
	ok(job.destination()==relay.desks[2].origin and not job.interact(),"empty site and return route")
	await counter(6)
	key(KEY_5)
	ok(job.taken and job.completed==0,"wrong counter cannot cash in")
	key(KEY_ESCAPE)
	key(KEY_M)
	key(KEY_J)
	await frames(2)
	ok(job.can_return() and g.hud.active.has("wild_return"),"return offered after pickup")
	key(KEY_ENTER)
	ok(g.page=="" and not job.chart and g.player.position.distance_to(relay.centers[2])<50.,"return to host without auto payout")
	await approach(2,0)
	relay.step(.05)
	key(KEY_J)
	var prior=g.scrap
	key(KEY_5)
	ok(job.host==-1 and job.completed==1 and g.scrap==prior+48,"quiet payout")
	key(KEY_J)
	key(KEY_5)
	ok(job.host==-1 and g.scrap==prior+48,"daily lock")
	key(KEY_ESCAPE)
	await counter(3)
	key(KEY_5)
	ok(job.tray.item.name=="FilterCartridge","visible pump cartridge")
	visit()
	key(KEY_E)
	g.simulate_buttons=[KEY_E]
	for i in 74:job.step(1./60.)
	g.simulate_buttons=[]
	ok(job.noisy and job.remaining>17. and field.strength()>3,"forced start attracts group")
	var planned=field.strength()
	ok(not g.swarm.arrivals.is_empty(),"spawns spread across frames")
	for step in planned:
		await frames(1)
		var before=g.swarm.live.size()
		field.step(.016)
		field.step(.016)
		ok(g.swarm.live.size()-before<=1,"catch-up limits skeleton builds "+str(step))
	ok(g.swarm.arrivals.is_empty() and g.swarm.live.size()==planned,"full wave deployed")
	var left=job.remaining
	g.player.position.x+=23.
	job.step(1.)
	ok(is_equal_approx(left,job.remaining),"leaving stops progress")
	visit()
	for i in 30:job.step(.1)
	g.save()
	left=job.remaining
	g.reset_game("range_load")
	ok(absf(job.remaining-left)<.01 and job.noisy,"defense restored")
	visit()
	for i in 162:job.step(.1)
	ok(job.ready and not g.swarm.live.is_empty(),"defense waves and restart")
	key(KEY_E)
	await counter(3)
	prior=g.scrap
	key(KEY_5)
	ok(job.completed==2 and g.scrap==prior+65,"forced payout")
	await counter(7)
	key(KEY_5)
	ok(job.tray.item.name=="CoolPack","cool pack in bay")
	key(KEY_J)
	key(KEY_5)
	ok(job.host==7 and job.pending==7,"cancel confirmation")
	key(KEY_5)
	ok(job.host==-1 and job.completed==2,"cancel without reward")
	key(KEY_ESCAPE)

func verify_pressure():
	await frames(2)
	place(origin+Vector3.UP*.1)
	relay.step(.1)
	o.escort=1
	o.step(.15)
	var guard=o.arms[0]
	var z=field.spawn(origin+Vector3.FORWARD*9.,0,true)
	var hp=z.hp
	ok(not o.fire(guard,2) and z.hp==hp,"guard does not shoot distant alert walker")
	z.pos=origin+Vector3.FORWARD*1.16
	field.walk(z,.01,g.player.position)
	ok(z.wind>0. and g.health==100.,"attack telegraphed")
	z.hp=12.
	ok(o.fire(guard,2) and z.hp>=1. and z.stun>0. and z.wind==0.,"guard staggers without stealing kill")
	g.swarm.reset()
	z=field.spawn(origin+Vector3.FORWARD*1.34,2,true)
	field.walk(z,.01,g.player.position)
	var health=g.health
	key(KEY_V)
	ok(z.stun>=1. and z.wind==0. and z.hp<z.max,"timed bash")
	g.shot_time=0.
	z.stun=0.
	z.attack=0.
	field.walk(z,.01,g.player.position)
	g.player.position.z+=2.5
	field.walk(z,.88,g.player.position)
	ok(g.health==health and z.stun>0.,"dodge")
	place(origin+Vector3.UP*.1)
	z.stun=0.
	z.attack=0.
	field.walk(z,.01,g.player.position)
	field.walk(z,.87,g.player.position)
	ok(g.health<health,"heavy hit")
	hp=z.hp
	g.swarm.hit(z,20.,true)
	ok(z.hp<=hp-20. and z.stun>.6,"headshot interrupts")
	g.swarm.reset()
	z=field.spawn(origin+Vector3.FORWARD*11.,0,false)
	g.simulate_buttons=[KEY_CTRL]
	field.walk(z,.016,g.player.position)
	ok(not z.alert,"quiet footsteps reduce detection")
	g.simulate_buttons=[]
	field.walk(z,.016,g.player.position)
	ok(z.alert,"ordinary approach detected")
	field.decoy=origin+Vector3(11,0,-14)
	field.distract()
	ok(z.bait and not z.alert,"sound draws pursuit away")
	w.melee_cd=0.
	g.shot_time=.22
	field.walk(z,.016,g.player.position)
	ok(z.alert and not z.bait,"gunfire takes priority over decoy")
	g.shot_time=0.
	g.hurt=0.
	z.pos=origin+Vector3.FORWARD*1.7
	z.node.position=z.pos
	z.node.rotation.y=0.
	g.swarm.hit(z,500.,true)
	ok(field.remains.size()==1,"personal kill leaves pack")
	g.pitch=-.6
	g.update_cam()
	field.step(.66)
	key(KEY_E)
	ok(field.searching!=null,"begin search")
	g.simulate_buttons=[KEY_E]
	field.step(.68)
	g.hurt=.62
	field.step(.04)
	ok(field.searching==null and field.remains.size()==1,"hit interrupts rummaging")
	g.hurt=0.
	g.camp.d.pack.fill(0)
	key(KEY_E)
	field.step(1.5)
	g.simulate_buttons=[]
	ok(field.remains.is_empty() and g.camp.d.pack[4]==1,"headshot supplies once")
	g.swarm.hit(field.spawn(origin+Vector3.FORWARD*3.,0,true),500.,false,true)
	ok(field.remains.is_empty(),"automated kill cannot farm equipment")
	g.swarm.reset()
	w.travel(2)
	ok(field.echo<=0. and not field.token.visible,"travel resets decoy")

func verify_ambush():
	place(origin+Vector3.UP*.1)
	await frames(2)
	g.simulate_buttons=[KEY_CTRL]
	g.yaw=0.
	g.pitch=-.26
	g.shot_time=0.
	g.stamina=100.
	g.update_cam()
	g.swarm.reset()
	field.reset()
	w.melee_cd=0.
	var p=g.player.position+Vector3.FORWARD*1.54
	var z=field.spawn(p,1,false)
	z.node.rotation.y=0.
	ok(not field.ambush(z),"no frontal stealth hit")
	z.node.rotation.y=PI
	g.stamina=19.
	ok(not field.ambush(z),"requires stamina")
	g.stamina=100.
	field.walk(z,.01,g.player.position)
	ok(field.ambush(z) and not z.alert,"quiet rear approach")
	key(KEY_V)
	ok(z.hp<=0. and g.stamina==80. and field.remains.size()==1,"single stealth takedown leaves supplies")
	w.melee_cd=0.
	z=field.spawn(p,2,false)
	z.node.rotation.y=PI
	var friend=field.spawn(p+Vector3.LEFT*8.,0,false)
	key(KEY_V)
	ok(z.hp>0. and z.hp<z.max and z.stun>1. and friend.alert,"heavy resists and alerts neighbours")
	g.simulate_buttons=[]
	g.swarm.reset()
	field.reset()
	w.spawn_pack(22,true)
	ok(field.strength()>=2 and g.swarm.live.size()==1,"large encounter queued")
	g.action("clear")
	ok(field.strength()==0,"clear also removes pending spawns")
	field.reset()

func verify_forest():
	var forest=w.trees
	var anchor=Vector3(-1532.,0.,-356.)
	var fast=g.fast
	await frames(1)
	forest.step(anchor,false)
	var pending=forest.pending.size()
	var n=forest.crown_bin.size()
	var band=forest.band
	forest.step(anchor,false)
	ok(forest.crown_bin.size()==n and forest.pending.size()==pending and forest.band==band,"catch-up tick skips extra foliage work")
	for i in 42:
		await frames(1)
		forest.step(anchor,false)
	ok(forest.pending.is_empty() and forest.grass_bin.size()==25 and forest.crown_queue.is_empty(),"full forest after travel")
	var cell=forest.center
	var previous=forest.grass_bin.duplicate()
	g.fast=not fast
	forest.step(anchor,false)
	ok(forest.grass_bin.size()==25 and forest.center==cell and forest.crown_bin.size()>0,"quality change keeps cover")
	for i in 42:
		await frames(1)
		forest.step(anchor,false)
	ok(forest.stale_grass.is_empty() and forest.grass_bin[cell]!=previous[cell],"refresh previous grass gradually")
	g.fast=fast
	var peak=0
	var ticks=0
	var collisions=true
	for i in 240:
		var p=anchor+Vector3(i*1.83,0,-i*1.24)
		await frames(1)
		var prev=forest.crown_bin.keys()
		var old_cell=forest.grove_center
		forest.step(p,false)
		if old_cell!=forest.grove_center:ticks+=1
		var builds=0
		for key in forest.crown_bin:
			if not key in prev:builds+=1
		peak=maxi(peak,builds)
		for x in range(-2,3):
			for z in range(-2,3):
				var tile=forest.center+Vector2i(x,z)
				if forest.near.has(tile) and not forest.body_bin.has(tile):collisions=false
	ok(peak==1 and ticks>=8 and collisions,"fast route across %d boundaries, peak %d new crown patch, no missing collisions"%[ticks,peak])
	forest.step(g.player.position,false)
	# Postal counters share the route but must respect letter discoveries.
	var mask=w.mail.read_mask
	w.mail.read_mask=0
	job.restore({"host":35,"kind":1,"taken":true,"point":job.survey(35)})
	ok(not job.can_return() and not job.tray.item,"locked postal route stays locked")
	w.mail.read_mask=1
	key(KEY_M)
	key(KEY_J)
	await frames(2)
	key(KEY_ENTER)
	ok(w.mail.current==0 and g.page=="" and g.player.position.distance_to(relay.centers[35])<55.,"postal job returns via correct letterbox")
	w.mail.read_mask=mask
	job.clear()

func verify_rain():
	var weather=w.weather
	var open=weather.mix(1.)
	weather.leaves=1.
	var woods=weather.mix(1.)
	weather.shield=1.
	weather.muffling=1.
	var roof=weather.mix(1.)
	ok(open.x>woods.x and woods.y>0. and open.z==0.,"canopy blend")
	ok(roof.x<open.x*.5 and roof.z>0. and roof.y==0.,"sheltered blend")
	ok(weather.mix(0.).is_zero_approx() and weather.layers.size()==3,"snow and dry silence")
	for stream in weather.layers:ok(stream.stream.loop and stream.stream.get_length()>20.,"continuous ambience")
