extends RefCounted
var g
var w
var num=0
var errors=0

func run(game):
	g=game
	w=g.frontier
	if g.mode=="weather":
		await showers()
		g.get_tree().quit()
		return
	if g.mode=="guns":
		await firearms()
		g.get_tree().quit()
		return
	if g.mode=="wtests":
		await tests()
		return
	await survey()
	g.get_tree().quit()

func set_point(i,offset,aim,t,ui):
	w.travel(i)
	var p=w.point(i)-Vector3.UP*.18
	g.player.position=p+offset
	g.player.velocity=Vector3.ZERO
	g.cam.position=Vector3.UP*1.67
	g.cam.look_at(p+aim)
	g.yaw=g.cam.rotation.y
	g.pitch=g.cam.rotation.x
	g.cam.fov=65.
	g.msg_time=0
	g.banner_time=0
	g.hud_hidden=not ui
	g.arms.visible=ui
	w.hour=t
	w.locate()
	w.land.light(t,g.player.position.x,g.player.position.z,g.player.position.y)
	w.trees.step(g.player.position,false)
	w.places.step(.3)
	w.wildlife.step(.033)
	w.bastion.step(.033)

func showers():
	g.reset_game("range")
	w.travel(1)
	g.arms.step(.6,0,false,false)
	g.set_physics_process(false)
	var wx=w.weather
	g.cheats[2]=true
	wx.override_mode=1
	for shot in [
		["rainflight",1,Vector3(29,.17,25),Vector3(46,5,31),16.2],
		["rainfield",2,Vector3(4,.2,13),Vector3(-5,7,-12),16.1],
		["rainlake",4,Vector3(-8,-4.2,63),Vector3(5,-7.,74),15.28],
		["snowfall",12,Vector3(13,3.5,-14),Vector3(0,12,-108),16.44],
		["snowlight",11,Vector3(5,.16,8),Vector3(-9,2,-6),18.46]]:
		set_point(shot[1],shot[2],shot[3],shot[4],false)
		wx.tick(14.)
		await g.snapshot(shot[0])
	w.open_map()
	g.hud_hidden=false
	await g.snapshot("forecast")
	g.menu("")
	var q=Vector3(350,0,-63)
	q.y=w.height(q.x,q.z)
	w.tent_pos=q
	w.tent=w.places.campfire(q)
	wx.basin()
	wx.filled=2.4
	set_point(1,q-w.point(1)+Vector3(2.65,.7,3.5),q-w.point(1)+Vector3(-.82,.85,0),17.73,false)
	wx.tick(12.)
	await g.snapshot("raincamp")
	g.hud_hidden=false
	await g.snapshot("basin")
	await rescues(true)
	print("WEATHER COMPLETE")

func survey():
	await g.snapshot("title")
	g.reset_game("range")
	w.travel(1)
	g.arms.step(.6,0,false,false)
	g.set_physics_process(false)
	await g.snapshot("hangar")
	w.open_map()
	await g.snapshot("worldmap")
	g.menu("pause")
	g.action("save_now")
	g.msg_time=0
	await g.snapshot("local_save")
	g.menu("")
	set_point(1,Vector3(29,.17,25),Vector3(46,5,31),16.2,false)
	await g.snapshot("airfield")
	set_point(2,Vector3(4,.2,13),Vector3(-5,7,-12),16.1,false)
	await g.snapshot("mill")
	set_point(2,Vector3(21,15,47),Vector3(-5,5,-12),17.89,false)
	await g.snapshot("mills")
	set_point(3,Vector3(-21,4,29),Vector3(-4,10,-15),15.63,false)
	await g.snapshot("dish")
	set_point(4,Vector3(5,1.6,3),Vector3(0,-8,95),15.6,false)
	await g.snapshot("harbour")
	set_point(5,Vector3(-22,12,38),Vector3(-5,16,-5),16.95,false)
	await g.snapshot("lighthouse")
	set_point(6,Vector3(3,.14,15),Vector3(0,4,-10),16.7,false)
	await g.snapshot("village2")
	set_point(8,Vector3(-2,.15,3),Vector3(10,2,-8),15.3,false)
	await g.snapshot("lodge")
	set_point(9,Vector3(-14,1.6,20),Vector3(-1,7,-7),15.3,false)
	await g.snapshot("arches")
	set_point(11,Vector3(5,.16,8),Vector3(-9,2,-6),18.59,false)
	await g.snapshot("snowvillage")
	set_point(12,Vector3(13,3.5,-14),Vector3(0,12,-108),16.44,false)
	await g.snapshot("longwall")
	set_point(14,Vector3(-6,3.26,33),Vector3(0,4,-7),14.76,false)
	await g.snapshot("fissure")
	set_point(15,Vector3(-14,5.6,27),Vector3(0,3,-4),17.64,false)
	await g.snapshot("crypt")
	set_point(16,Vector3(13,14,39),Vector3(0,4,-10),15.64,false)
	await g.snapshot("fortress")
	set_point(12,Vector3(12,18,-48),Vector3(0,24,-126),21.55,false)
	await g.snapshot("aurora")
	set_point(4,Vector3(-8,-4.2,63),Vector3(5,-7.,74),15.28,false)
	await g.snapshot("port")
	g.player.position=w.boat.BERTHS[4]+Vector3(-5.,1.67,1.)
	g.hud_hidden=false
	w.fish.start_cast()
	for j in 38:w.fish.step(.05)
	await g.snapshot("angling")
	w.open_map()
	g.action("wild_log")
	g.action("wild_fish")
	await g.snapshot("fishbook")
	g.menu("")
	w.travel(12)
	g.hud_hidden=false
	g.arms.visible=true
	g.arms.step(.6,0,false,false)
	g.msg_time=0
	w.bastion.key(KEY_J)
	for j in 536:
		w.bastion.step(.05)
		w.wildlife.step(.05)
	g.pitch=-.426
	g.update_cam()
	g.banner_time=0
	g.msg_time=0
	w.land.light(15.,0.,-1421.,104.,true)
	await g.snapshot("icewar")
	g.hud_hidden=true
	await g.snapshot("ice")
	w.bastion.key(KEY_K)
	g.pitch=-.62
	g.yaw=-.43
	g.update_cam()
	for j in 11:w.bastion.step(.05)
	await g.snapshot("fireline")
	print("IMAGES COMPLETE")

func firearms():
	g.reset_game("fun")
	g.banner_time=0
	g.msg_time=0
	g.set_physics_process(false)
	for i in range(3,7):
		g.set_weapon(i)
		g.arms.step(1.,0,false,false)
		g.cam.fov=69
		await g.snapshot("item"+str(i))
		g.arms.step(.63,0,true,false)
		g.cam.fov=[48.,58.,23.,48.,43.,52.,31.][i]
		await g.snapshot("aim"+str(i))
	print("GUNS COMPLETE")

func ok(condition,label):
	num+=1
	if not condition:errors+=1
	print("PASS " if condition else "FAIL ",label)

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func frames(n,keys=[]):
	g.simulate_buttons=keys
	for i in n:await g.get_tree().physics_frame
	g.simulate_buttons=[]

func tests():
	seed(1887)
	g.reset_game("story")
	g.menu("")
	await frames(3)
	var main_state=g.story_path()
	for i in 4:
		g.player.position=g.DIR[i]*76.68+Vector3.UP*.07
		g.yaw=-PI*i*.5
		g.pitch=0
		g.update_cam()
		key(KEY_E)
		await frames(4)
		ok(w.enabled and w.open_gate==i and g.gates[i].position.y>3,"exit "+str(i))
		await frames(152,[KEY_W])
		ok(w.enabled and w.edge()>87 and w.open_gate==-1 and g.gates[i].position.y<.1,"road clear, gate shuts "+str(i)+" "+str(g.player.position))
		g.player.position=g.DIR[i]*83.43+Vector3.UP*.07
		g.player.velocity=Vector3.ZERO
		key(KEY_E)
		await frames(138,[KEY_S])
		ok(not w.enabled and w.edge()<74,"return to city "+str(i))
	g.warp(0)
	key(KEY_G)
	ok(not g.save(true),"mid battle keeps checkpoint")
	key(KEY_F9)
	ok(g.fighting and not w.enabled,"no travel during assault")
	g.reset_game("range")
	key(KEY_F9)
	await frames(8)
	ok(w.enabled and w.flight.nearby() and g.actual_save!=main_state and g.camp.enabled,"separate discovery campaign")
	key(KEY_M)
	ok(g.page=="atlas","world atlas")
	g.action("wild_select_4")
	g.action("wild_set")
	ok(w.selected==4 and g.page=="","map waypoint")
	for i in range(1,w.NAMES.size()):
		var p=w.point(i)
		var hit=g.ray(p+Vector3.UP*.5,Vector3.DOWN,2.)
		ok(hit and absf(p.y-hit.position.y)<.68,"ground contact "+w.site_name(i))
	key(KEY_E)
	ok(w.flight.active and not g.arms.visible,"board aircraft")
	await frames(555,[KEY_W])
	ok(w.flight.active and w.flight.speed>30. and w.flight.agl>6.,"takeoff "+str(w.flight.pos))
	key(KEY_F12)
	ok(not g.manual_stamp.is_empty() and g.read_snapshot(g.actual_save+".manual").get("frontier",{}).get("modules",{}).get("air",{}).get("active",false),"pause snapshot in air")
	key(KEY_V)
	key(KEY_Q)
	ok(w.flight.cockpit and w.flight.orbiting,"camera and patrol")
	g.save()
	var last=w.flight.pos
	g.reset_game("range_load")
	ok(w.flight.active and w.flight.pos.distance_to(last)<1.2 and w.flight.orbiting,"resume in flight")
	key(KEY_G)
	ok(w.flight.autopilot,"engage automatic landing")
	var flight_elapsed=0
	while w.flight.autopilot and flight_elapsed<4000:
		w.flight.step(.05)
		flight_elapsed+=1
	ok(w.flight.grounded and w.flight.pos.distance_to(w.flight.HOME)<120.,"return landing "+str(w.flight.pos))
	w.travel(1)
	g.player.position=Vector3(371,.02,85.6)
	await frames(9)
	var food=g.camp.d.food
	key(KEY_E)
	ok(w.wildlife.riding and g.camp.d.food<food,"tame horse")
	await frames(9)
	key(KEY_H)
	await frames(151)
	ok(w.wildlife.rider_ctrl.calm_left>30. and w.wildlife.rider_ctrl.care_wait>40.,"calm horse while stopped")
	var start=g.player.position
	await frames(52,[KEY_W,KEY_SHIFT])
	ok(g.player.position.distance_to(start)>.42,"ride")
	key(KEY_V)
	key(KEY_SPACE)
	ok(not w.wildlife.riding,"dismount")
	key(KEY_P)
	ok(w.wildlife.rider_ctrl.bonded,"recall horse")
	for i in w.boat.BERTHS:
		w.travel(i)
		g.player.position=w.boat.BERTHS[i]+Vector3(-5.,1.85,0.)
		g.player.velocity=Vector3.ZERO
		await frames(14)
		ok(g.player.is_on_floor() and absf(g.player.position.y+6.33)<.32,"pier "+str(i)+" "+str(g.player.position))
		key(KEY_E)
		ok(w.boat.active and not g.arms.visible,"sailboat "+str(i))
		if i==4:
			w.selected=17
			key(KEY_Q)
			await frames(18)
			ok(w.boat.destination==17,"lake guidance")
			g.save()
			g.reset_game("range_load")
			ok(w.boat.active and w.boat.destination==17,"resumed voyage")
			var n=0
			while w.boat.destination>=0 and n<4900:
				n+=1
				w.boat.step(.05)
			ok(w.boat.pos.distance_to(w.boat.BERTHS[17])<6.,"jetty arrival "+str(w.boat.pos))
		key(KEY_E)
		ok(not w.boat.active,"disembark "+str(i))
	w.travel(4)
	g.player.position=w.boat.BERTHS[4]+Vector3(-5.,1.85,1.7)
	await frames(19)
	key(KEY_Y)
	ok(w.fish.stage==1 and not g.arms.visible,"cast from dock")
	for n in 225:
		w.fish.step(.04)
		if w.fish.stage==3:break
	ok(w.fish.stage==3,"bite window")
	g.simulate_buttons=[KEY_SPACE]
	w.fish.step(.02)
	ok(w.fish.stage==4,"hook fish")
	for n in 350:
		if w.fish.line_tension>.71:g.simulate_buttons=[]
		if w.fish.line_tension<.33:g.simulate_buttons=[KEY_SPACE]
		w.fish.step(.05)
		if w.fish.stage!=4:break
	g.simulate_buttons=[]
	ok(w.fish.stage==5 and w.fish.creel==1 and w.fish.records.size()==1,"land fish")
	w.fish.stop()
	g.save()
	g.reset_game("range_load")
	ok(w.fish.creel==1 and w.fish.landed==1,"keep catch through reload")
	w.travel(2)
	g.player.position=w.places.beacons[2]+Vector3(0,.1,2.)
	await frames(4)
	var old_scrap=g.scrap
	key(KEY_E)
	ok(2 in w.linked and g.scrap==old_scrap+60,"activate relay")
	key(KEY_E)
	ok(g.scrap==old_scrap+60,"no relay farming")
	g.player.position=w.point(2)+Vector3(0,.07,5.)
	g.yaw=PI
	g.pitch=-.1
	await frames(22)
	key(KEY_B)
	ok(w.tent_pos!=null and g.scrap==old_scrap+35,"field camp")
	var wx=w.weather
	ok(is_instance_valid(wx.pot_water) and wx.filled<.01,"camp has empty catch basin")
	ok(wx.front(Vector3.ZERO,16.6)>.9 and wx.front(Vector3.ZERO,15.2)<.01,"forecast passes west to east")
	ok(wx.snow(w.point(12))>.9 and wx.snow(w.point(4))<.1,"northern snow and coastal rain")
	var start_rules=g.cheats[2]
	g.cheats[2]=true
	wx.cycle()
	wx.collect(wx.now(),110.)
	ok(wx.filled==3.,"rainwater storage cap")
	var old_load=g.camp.d.pack[2]
	g.camp.d.pack[2]=50
	key(KEY_U)
	ok(wx.filled==3. and g.camp.d.pack[2]==50,"overweight leaves water in basin")
	g.camp.d.pack[2]=old_load
	key(KEY_U)
	ok(wx.filled==2. and g.camp.d.pack[2]==old_load+1,"fill bottle with untreated water")
	wx.cycle()
	wx.rest(6.)
	ok(wx.filled==2. and wx.front(Vector3.ZERO,16.6)==0.,"no collection when dry")
	wx.cycle()
	g.cheats[2]=start_rules
	await frames(5)
	var stock=g.camp.d.food
	key(KEY_E)
	ok(g.camp.d.food==stock+2 and w.fish.creel==0,"cook landed fish")
	w.rest_cd=0
	var old_time=w.hour
	key(KEY_E)
	ok(fposmod(w.hour-old_time,24.)>5.9,"rest")
	key(KEY_N)
	await frames(5)
	ok(w.binoculars and not g.arms.visible and g.cam.fov<16.,"optics")
	key(KEY_N)
	for a in w.ANIMALS:w.journal_animal(a,true,false)
	ok(w.fauna.size()==6,"field journal")
	g.save()
	g.reset_game("range_load")
	ok(w.fauna.size()==6 and 2 in w.linked and w.tent_pos!=null and w.wildlife.rider_ctrl.bonded,"survey state")
	ok(wx.filled>=2. and is_instance_valid(wx.pot_water),"camp water through reload")
	await frames(5)
	g.cheats=[true,true,true,true,false]
	g.action("rush")
	var reserved=w.threat.strength()
	ok(reserved>1 and not g.swarm.arrivals.is_empty(),"field horde queues on reload")
	var outside=true
	for pending in g.swarm.arrivals:
		if w.relay.safe(pending.pos,4.) or w.hearth.protected(pending.pos):outside=false
	ok(outside,"field horde reserves outside shelter")
	await frames(5)
	ok(g.swarm.live.size()>1 and g.swarm.live.size()<=6,"field horde arrives over multiple frames")
	g.action("clear")
	await frames(3)
	ok(w.threat.strength()==0,"horde purge includes pending arrivals")
	w.travel(1)
	g.player.position=Vector3(349,.05,-42)
	g.yaw=0.
	g.pitch=0.
	await frames(6)
	var prey=w.wildlife._new(3,Vector3(349,0,-54),0.,99)
	g.cam.look_at(prey.body_pos)
	g.shot_time=0
	g.arms.change=0
	g.shoot()
	ok(prey.dead or prey.hp<=0,"live line-of-sight rifle hit on predator")
	var pack=w.wildlife._new(4,Vector3(352,0,-51),0.,100)
	g.explode(pack.pos,6.,333.)
	ok(pack.hp<=0,"field explosion damages wildlife")
	w.open_map()
	g.action("wild_log")
	g.action("wild_fish")
	ok(w.fish_log and w.logtab and w.fish.records.size()==1,"open fishing records")
	g.menu("")
	key(KEY_F10)
	await frames(5)
	ok(w.bastion.distance<20,"arrive on wall")
	key(KEY_J)
	await frames(46)
	ok(w.in_battle(),"ignite beacon")
	key(KEY_K)
	key(KEY_L)
	ok(w.bastion.oil_burn>0 and w.bastion.cannon_cd>0,"both defensive mechanisms")
	key(KEY_F5)
	ok(w.in_battle() and w.enabled,"no teleport in battle")
	var t=0
	while w.bastion.active and t<2000:
		w.wildlife.step(.05)
		w.bastion.step(.05)
		t+=1
		if t%21==0:g.action("clear")
	ok(w.bastion.watch_count>=1 and not w.in_battle(),"successful defense")
	key(KEY_F5)
	ok(not w.enabled and g.cam.far<=412 and not w.root.visible,"sanctuary and camera reset")
	g.reset_game("range_load")
	key(KEY_F9)
	ok(w.bastion.watch_count>=1,"watch progress after city save")
	key(KEY_F8)
	g.action("toggle_0")
	ok(g.cheats[0]==false,"cheats work outdoors")
	key(KEY_F8)
	g.action("home")
	ok(not w.enabled and g.page=="home","home menu")
	g.reset_game("fun")
	key(KEY_F9)
	ok(not g.camp.enabled and g.cheats[0] and w.bastion.watch_count==0,"separate sandbox")
	key(KEY_F5)
	g.reset_game("new")
	g.scrap=1240
	key(KEY_F12)
	g.scrap=451
	g.save()
	g.menu("pause")
	ok(g.manual_stamp!="" and g.auto_stamp!="","two timestamps")
	g.action("load_manual")
	ok(g.page=="restore","confirm load screen")
	key(KEY_ESCAPE)
	ok(g.page=="pause" and g.scrap==451,"cancel restore")
	g.action("load_manual")
	g.action("load_ok")
	ok(g.scrap==1240 and g.page=="","manual slot independent")
	g.menu("pause")
	g.action("load_auto")
	g.action("load_ok")
	ok(g.scrap==451,"restore auto save")
	g.scrap=1620
	g.save()
	var bad=FileAccess.open(g.actual_save,FileAccess.WRITE)
	bad.store_8(1)
	bad.close()
	g.reset_game("load")
	ok(g.scrap==451 and g.feedback.contains("备份"),"recover corrupted primary copy")
	for i in range(3,7):
		g.set_weapon(i)
		await frames(16)
		var rounds=g.mag[i]
		g.shoot()
		await frames(28)
		ok(g.mag[i]==rounds-(3 if i==4 else 1),"fire "+g.GUNS[i])
		g.reload_gun()
		await frames(141)
		ok(g.mag[i]==rounds,"reload "+g.GUNS[i])
	g.save()
	var file=FileAccess.open(g.actual_save,FileAccess.READ)
	var state=file.get_var()
	file.close()
	state.erase("frontier")
	state.mag=[17,5,4]
	state.ammo=[83,30,12]
	state.weapon=2
	file=FileAccess.open(g.actual_save,FileAccess.WRITE)
	file.store_var(state)
	file.close()
	g.reset_game("load")
	ok(g.mag.size()==7 and g.ammo.size()==4 and g.mag[0]==17 and g.ammo[3]==114 and g.weapon==2,"legacy defense save migration")
	await rescues(false)
	# The rescue scenario advances a flight by hand in one frame. Let the
	# normal end-of-frame cleanup run after the final load, as in play.
	await frames(5)
	print("WORLD_TESTS_COMPLETE ",num," failures ",errors)
	g.get_tree().quit(1 if errors else 0)

func rescues(photos):
	g.reset_game("range")
	w.travel(1)
	var f=w.flight
	var pop=g.camp.d.pop
	g.hud_hidden=false
	w.hour=20.5
	w.weather.override_mode=0
	w.weather.tick(20.)
	key(KEY_E)
	g.simulate_buttons=[KEY_W]
	for i in 211:f.step(.04)
	g.simulate_buttons=[]
	for id in f.RESCUE_SITES:
		w.selected=id
		key(KEY_J)
		for i in 4600:
			f.step(.04)
			if f.circling and f._distance_to_signal<227.:break
		ok(f.searchlight and f.search_id==id and f.circling,"reach rescue zone "+str(id))
		if photos:
			w.locate()
			w.trees.step(f.pos,true)
			w.land.light(w.hour,f.pos.x,f.pos.z,f.pos.y)
			w.places.step(.1)
			for i in 105:f.step(.04)
			g.banner_time=0
			g.msg_time=0
			await g.snapshot("lightplane")
		g.simulate_buttons=[MOUSE_BUTTON_RIGHT]
		for i in 1800:
			f.step(.04)
			if f.focus_time>=f.LOCK_TIME:break
		if photos:await g.snapshot("lighttarget")
		key(KEY_F)
		ok(id in f.rescues,"unobstructed signal and dispatch "+str(id))
		g.simulate_buttons=[]
		for i in 8:f.step(.04)
		if photos:return
	ok(g.camp.d.pop==pop+6,"residents returned to community")
	g.reset_game("range_load")
	ok(f.rescues.size()==5,"air rescue records restored")
