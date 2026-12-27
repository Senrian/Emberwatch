extends RefCounted
var g
var w
var a
var errors=[]
var count=0

func ok(condition,label):
	count+=1
	if not condition:
		errors.append(label)
		print("FAIL ",label)

func press(code):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	g._input(ev)

func frames(n):
	for i in n:await g.get_tree().process_frame

func run(game):
	g=game
	w=g.frontier
	if g.mode=="academyshots":await g.snapshot("title")
	g.reset_game("range")
	g.menu("home")
	g.playing=false
	press(KEY_Y)
	await frames(6)
	a=w.academy
	ok(w.enabled and a and a.here(g.player.position),"menu entry")
	print("Academy ready ",g.player.position," ",g.page," batches ",a.halls.counts)
	if g.mode=="loreshots":await lore_view()
	elif g.mode=="lore":await lore_run()
	elif g.mode=="academyshots":await shots()
	else:await journey()
	print("LORE_TESTS_COMPLETE " if g.mode=="lore" else "ACADEMY_TESTS_COMPLETE ",count," failures ",errors.size())
	g.get_tree().quit(0 if errors.is_empty() else 1)

func photo(label,p,look,hour):
	var dir=(look-p-Vector3.UP*1.65).normalized()
	a.place(p,atan2(-dir.x,-dir.z),asin(dir.y))
	w.hour=hour
	w.land.light(w.hour,g.player.position.x,g.player.position.z,g.player.position.y)
	w.weather.tick(4.)
	g.msg_time=0.
	g.hud_hidden=true
	a.halls.step(.2)
	await frames(5)
	await g.snapshot(label)

func shots():
	g.set_physics_process(false)
	g.cheats[2]=true
	w.weather.override_mode=2
	await photo("bridge",Vector3(1.6,.04,102),Vector3(0,15,0),17.34)
	await photo("causeway",Vector3(55,9,92),Vector3(-2,14,-2),17.41)
	await photo("castle",Vector3(-69,16,92),Vector3(0,13,0),16.7)
	await photo("court",Vector3(4.3,.03,25.02),Vector3(-3,8,0),17.8)
	await photo("courtyard",Vector3(8.1,.03,22.95),Vector3(-3,7,0),18.38)
	await photo("great",Vector3(0,.03,1),Vector3(0,5.25,-26),19.23)
	await photo("library",Vector3(-19,.06,-10),Vector3(-24,2.8,-17),18.9)
	await photo("alchemy",Vector3(20,.06,-12),Vector3(24,2.5,-16.9),19.)
	await photo("spire",Vector3(0,43.1,-34.1),Vector3(0,46.,-38),20.8)
	await photo("lake",Vector3(.38,43.1,-32.15),Vector3(4,2,40),17.7)
	await photo("night",Vector3(49,4,112),Vector3(0,12,0),21.52)
	await photo("atlas_base",Vector3(0,.05,-23.86),Vector3(0,4,-26),17.22)
	g.hud_hidden=false
	await g.snapshot("hud")
	press(KEY_M)
	press(KEY_Y)
	await g.snapshot("atlas")
	press(KEY_ESCAPE)
	a.seals=3
	press(KEY_E)
	await g.snapshot("lesson")
	press(KEY_ESCAPE)
	a.seals=7
	a.ascend()
	press(KEY_Q)
	var ride=a.ride
	ride.distance=ride.target(2)-20.
	ride.index=2
	await g.snapshot("aerial")
	ride.distance=ride.target(4)-27.
	ride.index=4
	ride.score=3
	await g.snapshot("fly")
	ride.index=8
	ride.distance=ride.target(8)-21.
	await g.snapshot("flight")
	press(KEY_ESCAPE)

func journey():
	ok(a.halls.counts>30,"merged detail")
	a.restore({})
	ok(a.seals==0 and a.spent==-1,"old save defaults")
	ok(not g.arms.visible and w.indoor(),"protected campus")
	var hp=g.health
	g.wound(33.)
	ok(g.health==hp,"warded bridge")
	press(KEY_M)
	press(KEY_Y)
	var m=w.east.atlas.world
	ok(g.page=="atlas" and m.current()==110 and m.caption(110)!="","map selects academy")
	press(KEY_SPACE)
	ok(m.target_id()==110,"academy waypoint")
	if g.page!="atlas":press(KEY_M)
	press(KEY_Y)
	press(KEY_ENTER)
	ok(g.page=="" and a.here(g.player.position),"atlas arrival")
	await frames(7)
	a.place(Vector3(-1.9,.11,141.),0.,.0)
	await walk(325,[KEY_W,KEY_SHIFT])
	print("STONE BRIDGE ",g.player.position-a.ORIGIN)
	ok(g.player.position.z-a.ORIGIN.z<104 and g.player.position.y>3.8,"shore connects to bridge")
	a.place(Vector3(-1.91,.09,46),0.,.01)
	await walk(325,[KEY_W,KEY_SHIFT])
	print("GATE ",g.player.position-a.ORIGIN)
	ok(g.player.position.z-a.ORIGIN.z<5.4 and g.player.position.y>3.8,"bridge to gate")
	a.place(Vector3(0,.14,7.),.0,.12)
	await walk(150,[KEY_W,KEY_SHIFT])
	print("HALL ",g.player.position-a.ORIGIN)
	ok(g.player.position.z-a.ORIGIN.z< -5.,"hall entry")
	for side in [-1,1]:
		a.place(Vector3(0,.1,-11),-side*PI/2,.01)
		await walk(151,[KEY_W,KEY_SHIFT])
		print("WING ",side," ",g.player.position-a.ORIGIN)
		ok((g.player.position.x-a.ORIGIN.x)*side>15.,"side arch")
	a.place(Vector3(0,.05,20.3),0.,0.)
	w.hour=17.3
	press(KEY_E)
	ok(w.hour>21.,"courtyard dial")
	for i in 3:
		a.place(a.HOSTS[i]+Vector3(0,0,1.64),0.,0.)
		press(KEY_E)
		ok(a.halls.hosts[i].voice>0 and g.page=="","talk "+str(i))
	a.place(Vector3(0,.1,-23.7),.0,.1)
	press(KEY_E)
	ok(a.seals==0 and g.page=="","locked stars")
	for i in 3:
		a.place(a.DESKS[i]+Vector3(0,.06,2.21),0.,.05)
		await frames(6)
		press(KEY_E)
		ok(g.page=="lesson" and a.course==i,"lesson "+str(i))
		if g.page!="lesson":continue
		press(KEY_H)
		ok(a.hints,"show hint")
		press(KEY_3)
		press(KEY_R)
		ok(a.heat==0 and a.progress==0 and a.angles==[3,2,2],"reset")
		if i==0:
			await frames(161)
			ok(a.playback==-1,"playback ended")
			for k in [KEY_1,KEY_3,KEY_2,KEY_3]:press(k)
		if i==1:
			for k in [0,0,0,2]:g.action("sch_"+str(k))
		if i==2:
			var start=g.skill_pts
			for k in [KEY_1,KEY_2,KEY_3]:press(k)
			ok(g.skill_pts==start+1,"award")
		ok(a.done and a.passed(i),"solved "+str(i))
		press(KEY_ENTER)
		if i==0:
			g.periodic_checkpoint()
			g.finish_checkpoint()
			a.seals=0
			g.reset_game("range_load")
			await frames(5)
			ok(a.seals==1 and a.here(g.player.position),"background save and resume")
	await frames(24)
	print("TOWER ",g.player.position-a.ORIGIN)
	ok(a.seals==7 and g.player.is_on_floor() and g.player.position.y>46.9,"tower floor")
	g.save()
	g.reset_game("range_load")
	await frames(10)
	ok(a.seals==7 and a.station()==4,"save on tower")
	press(KEY_Q)
	var ride=a.ride
	ok(g.page=="skyride" and ride.gates.visible,"flight begins")
	press(KEY_SPACE)
	ok(ride.paused,"hover")
	g.simulate_buttons=[KEY_D]
	ride.step(.04)
	ok(ride.swivel.x<0 and not ride.staff.visible,"pan around while hovering")
	g.simulate_buttons=[]
	press(KEY_SPACE)
	var scrap=g.scrap
	var clearance=INF
	for j in int(ride.length):
		var p=ride.point(j)
		for lane in [-1,0,1]:
			var sidestep=lane*minf(1.,j/39.)*10.5
			var at=a.ORIGIN+p+ride.right(j)*sidestep
			var hit=g.ray(at,Vector3.DOWN,3.)
			if not hit.is_empty():clearance=minf(clearance,at.y-hit.position.y)
	ok(clearance>1.1,"flight clearance "+str(clearance))
	for j in 2:
		for frame in 1650:
			if ride.finished:break
			var goal=ride.SLOTS[mini(9,ride.index)]*ride.GAP
			g.simulate_buttons=[KEY_W]
			if absf(goal-ride.sidestep)>.22:g.simulate_buttons.append(KEY_D if goal>ride.sidestep else KEY_A)
			ride.step(1./30.)
		ok(ride.finished and ride.score==10 and a.best==10,"all rings")
		ok(g.scrap==scrap+80,"flight prize once")
		if j==0:press(KEY_R)
	g.simulate_buttons=[]
	press(KEY_E)
	ok(g.page=="" and not ride.gates.visible and g.cam.position.length()<2.,"dismount")
	g.reset_game("range_load")
	ok(a.best==10 and a.station()==4,"flight record and safe position")
	var level=g.skill_pts
	press(KEY_E)
	ok(a.station()==2,"return to hall")
	press(KEY_E)
	ok(a.station()==4 and g.skill_pts==level,"no duplicate bonus")
	press(KEY_J)
	ok(g.player.position.z>a.ORIGIN.z+30,"gate recall")
	a.place(Vector3(0,.1,21.),0.,.0)
	w.travel(19)
	await frames(4)
	ok(not a.here(g.player.position) and not g.arms.visible,"Cedar remains a sanctuary")
	a.place(Vector3(320,.1,180.),0.,.0)
	await frames(7)
	ok(not a.here(g.player.position) and g.arms.visible,"weapons restored")
	a.place(Vector3(320,.1,180.),0.,.0)
	g.hurt=0.
	g.health=35.
	g.cheats[0]=false
	g.wound(9.)
	ok(g.health>50 and a.spent==w.night_count,"protect low health outside")
	g.hurt=0.
	g.health=35.
	g.wound(9.)
	ok(g.health<30.,"once per day")
	g.save()
	g.reset_game("range_load")
	ok(a.spent==w.night_count and a.seals==7,"ward state persisted")
	w.travel(a.ID)
	press(KEY_J)
	ok(a.here(g.player.position) and g.player.position.z<a.ORIGIN.z+26,"courtyard shortcut")

func walk(ticks,keys):
	g.stamina=100.
	g.simulate_buttons=keys
	for i in ticks:await g.get_tree().physics_frame
	g.simulate_buttons=[]

func lore_view():
	var l=a.lore
	g.set_physics_process(false)
	g.cheats[2]=true
	w.weather.override_mode=2
	l.tick(.04)
	await photo("annex",Vector3(23.6,.055,2.71),Vector3(24.1,2.61,-8.94),18.8)
	await photo("herbs",Vector3(22.43,.03,-4.6),Vector3(28.4,1.42,-6.69),19.1)
	await photo("cabinet",Vector3(23.44,.03,-21.25),Vector3(25.87,2.01,-26.21),19.1)
	await photo("supper",Vector3(1.74,.04,-.71),Vector3(5.01,1.42,-4.81),17.91)
	await photo("reading",Vector3(-22.51,.03,.8),Vector3(-27.7,1.87,-7.94),18.64)
	a.place(Vector3(23.6,.15,-24.7),0.,.05)
	g.hud_hidden=false
	await g.snapshot("door")
	press(KEY_K)
	await g.snapshot("journal")
	press(KEY_ESCAPE)
	g.set_physics_process(true)
	for j in 6:
		l.locate(j)
		await frames(9)
		g.msg_time=0.
		g.hud_hidden=true
		await g.snapshot("east"+str(j))
		var n=l.creatures[j].home
		var diff=(g.player.position-n).normalized()
		g.player.position=n+Vector3.UP*.05+diff*2.52
		g.pitch=-.26 if j==1 else -.34
		g.update_cam()
		await frames(3)
		g.hud_hidden=false
		press(KEY_E)
		if j in [1,2,5]:await g.snapshot("aid"+str(j))
		press(KEY_ESCAPE)
	g.set_physics_process(false)
	l.exhibit.visit()
	l.seen=63
	l.exhibit.tick(.15)
	g.hud_hidden=true
	g.msg_time=0.
	await g.snapshot("gallery")
	g.player.position=l.exhibit.museum.to_global(Vector3(.6,.09,5.7))
	g.yaw=l.exhibit.museum.rotation.y-1.27
	g.pitch=.026
	g.update_cam()
	await g.snapshot("display")
	g.hud_hidden=false
	l.to_school()
	var v=l.vault
	v.prompt(2)
	await g.snapshot("entry")
	v.start()
	for j in 90:v.step(1./60.)
	await g.snapshot("undercroft")
	v.clean()
	for k in [0,1,2,3,4]:v.spawn(k,Vector3((k-2)*3.,0.,4.-abs(k-2)*.65),k)
	for j in 23:v.step(1./60.)
	await g.snapshot("parade")
	g.hud_hidden=true
	await g.snapshot("monsters")
	v.clean()
	v.spawn(4,Vector3(-.9,.0,4.),0)
	v.spawn(2,Vector3(2.,.0,6.),0)
	for j in 18:v.step(1./60.)
	g.hud_hidden=false
	await g.snapshot("demon")
	v.leave()
	g.set_physics_process(true)

func lore_run():
	var l=a.lore
	l.restore({})
	ok(l.seen==0 and l.clears==0,"old save")
	for clip in ["liyao_0","liyao_1","watch_0","watch_1","shen_0","shen_1","shen_2"]:
		var audio=load("res://assets/academy/voices/"+clip+".ogg")
		ok(audio is AudioStreamOggVorbis and audio.get_length()>1. and not audio.loop,"voice "+clip)
	press(KEY_K)
	ok(g.page=="familiar","journal shortcut")
	g.action("lore_school")
	ok(a.here(g.player.position) and g.page=="","wing direct")
	a.place(a.HOSTS[2]+Vector3.BACK*1.45,0.,0.)
	press(KEY_E)
	ok(a.talker==a.halls.hosts[2] and a.caption.contains("暖砂"),"apothecary subtitle")
	ok(a.voice!=null and a.voice.playing,"speech starts")
	press(KEY_K)
	ok(a.talker==null and not a.voice.playing,"menu stops dialogue")
	press(KEY_ESCAPE)
	a.place(l.KEEPERS[1][2]+Vector3.BACK*1.25,0.,0.)
	press(KEY_E)
	ok(a.talker==l.residents[1] and a.caption.contains("铃声"),"night watch warning")
	for j in 6:
		press(KEY_K)
		press(KEY_1+j)
		await frames(10)
		var p=l.creatures[j].home
		ok(w.east.nearest==l.RECORDS[j][0],"eastern site "+str(j))
		g.simulate_buttons=[KEY_W]
		for k in 160:
			await g.get_tree().physics_frame
			if g.player.position.distance_to(p)<2.46:break
		g.simulate_buttons=[]
		print("TRACK ",j," ",g.player.position," distance ",g.player.position.distance_to(p))
		press(KEY_E)
		ok(g.page=="familiar" and l.waiting==j,"walk to spirit "+str(j))
		if g.page!="familiar":
			g.menu("")
			g.player.position=p+Vector3.UP*.1+Vector3.BACK*1.82
			press(KEY_E)
		var correct=l.RECORDS[j][12]
		press(KEY_1+(correct+1)%3)
		ok(not l.known(j) and not l.feedback.is_empty(),"incorrect aid")
		press(KEY_1+correct)
		ok(l.known(j),"pact")
		if j in [2,5]:
			press(KEY_ENTER)
			ok(g.page=="seal","side case")
		press(KEY_ESCAPE)
	ok(l.seen==63,"six bonds")
	press(KEY_K)
	press(KEY_7)
	await frames(9)
	var gallery=l.exhibit
	ok(gallery.museum.visible and gallery.lit==63 and g.player.is_on_floor(),"gallery entry and displays")
	for i in 6:
		g.player.position=gallery.shelves[i].base.global_position+gallery.museum.global_basis.z*1.74+Vector3.UP*.12
		await frames(4)
		press(KEY_E)
		ok(g.page=="familiar" and l.selected==i,"inspect display "+str(i))
		press(KEY_ESCAPE)
	g.player.position=gallery.guide.node.global_position+gallery.museum.global_basis.z*1.47
	press(KEY_E)
	ok(gallery.line>0 and a.talker==gallery.guide and a.caption.contains("带回东岸"),"guide recognizes completed collection")
	var flat=w.east.props.homes[0]
	g.player.position=flat.tr*Vector3(-1.4,.14,-6.72)
	await frames(12)
	ok(gallery.flat.visible and gallery.proximity()==7 and gallery.tokens[0].visible,"at home showcase")
	g.reset_game("range_load")
	await frames(6)
	ok(l.seen==63,"bonds persisted")
	l.to_school()
	await frames(4)
	for k in [1,3,4,2,0]:
		var d=l.SPECIAL[k][0]
		a.place(d+Vector3(-2.,.05,0.) if k==1 else d+Vector3(0,.05,-1.24 if k in [3,4] else 1.45),0.,0.)
		await frames(4)
		press(KEY_E)
		print("STATION ",k," picked ",l.nearby()," ",g.page)
		if k==1:ok(l.supper==w.night_count,"meal")
		if k==2:
			ok(g.page=="familiar","fireside book")
			press(KEY_ESCAPE)
	ok(l.tonic==3,"herbs both gathered")
	ok(g.page=="seal","door")
	var v=l.vault
	var start=g.player.position
	if g.page!="seal":v.prompt(2)
	press(KEY_ENTER)
	await frames(90)
	ok(g.page=="delve" and v.active and v.monsters.size()==4,"first wave")
	ok(g.player.is_on_floor() and absf(g.player.position.y-v.world.y)<.1,"dry floor")
	g.save()
	var slot=g.read_snapshot(g.actual_save)
	ok(slot.at.distance_to(start)<.01,"quit saves return point")
	press(KEY_ESCAPE)
	ok(v.paused,"pause")
	press(KEY_ENTER)
	g.cheats[0]=false
	v.bite(18)
	var health=v.health
	press(KEY_R)
	ok(v.vials==2 and v.health>health,"drink tonic")
	press(KEY_SPACE)
	v.bite(25.)
	ok(v.health==v.capacity and v.roll>0,"dodge")
	press(KEY_Q)
	ok(v.pulse>0,"pulse")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	ok(g.page=="" and not v.active and g.player.position.distance_to(start)<.1,"safe retreat")
	for mode in [0,1]:
		v.prompt(mode)
		press(KEY_ENTER)
		await frames(76)
		g.player.position=v.sets[mode].circle.global_position
		var mob=v.monsters[0]
		press(KEY_E)
		if mode==0:
			ok(not v.spent,"emergency kit waits for damage")
			v.bite(27.)
			press(KEY_E)
			ok(v.spent and v.health==v.capacity,"emergency kit heals")
		else:
			ok(v.spent and mob.stun>3 and mob.hp==mob.max-48.,"generator discharges")
			press(KEY_E)
			ok(mob.hp==mob.max-48.,"generator single use")
		v.leave()
	v.prompt(2)
	var old=g.health
	v.start()
	await frames(860)
	ok(v.health<v.capacity and g.health==old,"enemies threaten shield only")
	v.finish(false)
	press(KEY_ESCAPE)
	ok(l.tonic==3 and g.health==old,"no loss after failure")
	for kind in 3:
		v.prompt(kind)
		press(KEY_ENTER)
		var frames_spent=0
		while g.page=="delve" and frames_spent<3000:
			frames_spent+=1
			if not v.monsters.is_empty():
				var near=v.monsters[0]
				for z in v.monsters:
					if z.node.global_position.distance_to(g.player.position)<near.node.global_position.distance_to(g.player.position):near=z
				var dir=(near.node.global_position+Vector3.UP*v.HEIGHT[near.kind]*.64-g.cam.global_position).normalized()
				g.yaw=atan2(-dir.x,-dir.z)
				g.pitch=asin(dir.y)
				g.update_cam()
				v.held=true
				if near.node.global_position.distance_to(g.player.position)<4.:press(KEY_Q)
				if v.health<56:press(KEY_R)
			await g.get_tree().physics_frame
		print("CASE ",kind," ticks ",frames_spent," defeated ",v.score," health ",v.health)
		ok(v.passed and g.page=="seal","combat clear "+str(kind))
		v.leave()
	ok(l.clears==3 and l.tier==7,"all three cases")
	a.place(l.KEEPERS[1][2]+Vector3.BACK*1.25,0.,0.)
	press(KEY_E)
	ok(a.talker==l.residents[1] and a.caption.contains("停了"),"night watch remembers victory")
	g.reset_game("range_load")
	await frames(6)
	ok(l.seen==63 and l.tier==7 and l.tonic==0 and a.here(g.player.position),"persist results and return to safe floor")
	await street_case()

func street_case():
	var road=w.threat
	var rescue=road.escort
	var safety=road.safety
	w.travel(201)
	await frames(28)
	var district=w.east
	var life=district.life
	var watch=district.watch
	ok(not life.actors.is_empty(),"community populated before alarm")
	var origin={}
	for i in life.actors:origin[i]=life.actors[i].node.position
	watch.start()
	ok(watch.active and not life.actors.is_empty(),"evacuation begins with visible residents")
	await frames(31)
	var left=false
	for i in life.actors:
		var r=life.actors[i]
		if origin[i].distance_to(r.node.position)>.45 or not r.node.visible:left=true
	ok(left,"people retreat during countdown")
	watch.clock=.01
	await frames(4)
	ok(life.actors.is_empty(),"streets empty after lockdown")
	watch.stop()
	w.travel(214)
	await frames(9)
	press(KEY_K)
	press(KEY_8)
	print("ESCORT ",rescue.lane," page ",g.page)
	ok(rescue.active,"open rescue from journal")
	if not rescue.active:return
	g.cheats[0]=true
	g.cheats[4]=false
	await frames(97)
	var r=rescue.crew
	if rescue.pack.is_empty():
		ok(false,"infection wave in industrial zone")
		return
	var z=rescue.pack[0]
	print("CHASE npc=",r.safety.id," picked=",z.civil," at ",z.pos)
	ok(z.civil==r.safety.id and z.alert,"infected pursue exposed civilian")
	var loc=r.node.position
	var block=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(5.,3.,.36)
	block.add_child(shape)
	w.root.add_child(block)
	block.position=loc+rescue.direction*3.+Vector3.UP
	block.rotation.y=atan2(rescue.direction.x,rescue.direction.z)
	await frames(21)
	ok(z.civil!=r.safety.id,"solid obstacle prevents targeting")
	block.queue_free()
	await frames(3)
	g.swarm.hit(z,1.,false)
	z.wind=.0
	road.walk(z,.016,g.player.position)
	ok(z.civil<0 and z.focus_time>0.,"player shot attracts pursuer")
	z.focus_time=.0
	z.rethink=.0
	z.attack=.0
	z.stun=.0
	z.pos=loc+rescue.direction*1.19
	z.node.position=z.pos
	road.walk(z,.016,g.player.position)
	ok(z.civil==r.safety.id and z.wind>0.,"wind-up against NPC")
	g.swarm.hit(z,1.,true)
	ok(z.stun>.0 and z.wind==.0 and r.safety.down<=0.,"precision shot interrupts strike")
	z.focus_time=.0
	z.stun=.0
	z.attack=.0
	z.rethink=.0
	var hp=g.health
	await frames(36)
	print("VICTIM ",r.safety.down," hp ",g.health," target ",z.civil)
	ok(r.safety.down>0. and g.health==hp,"intended victim takes blow")
	g.player.position=loc-rescue.direction*1.32
	press(KEY_E)
	ok(r.safety.down==.0 and r.safety.grace>0.,"aid key revives citizen")
	for enemy in rescue.pack:
		if enemy.hp>0:g.swarm.hit(enemy,9999.,true)
	var gain=g.scrap
	var id=r.safety.id
	for i in 950:
		if not rescue.active:break
		g.player.position=r.node.position-rescue.direction*2.1
		for enemy in rescue.pack:
			if enemy.hp>0:
				g.swarm.hit(enemy,9999.,true)
				gain=g.scrap
		await g.get_tree().physics_frame
	print("FINISH RESCUE ",rescue.active," ",r.node.position," / ",rescue.lane[0])
	ok(not rescue.active and g.scrap==gain+55 and a.lore.rescued==w.night_count,"deliver mechanic to extraction")
	ok(not safety.actors.has(id) and not r.node.visible,"retire rescued actor")
	g.reset_game("range_load")
	await frames(6)
	ok(a.lore.rescued==w.night_count and not rescue.active,"rescue reward survives load")
	rescue.start()
	var before=g.scrap
	rescue.crew.node.position=rescue.lane[0]+rescue.direction*1.55
	rescue.step(.016)
	ok(not rescue.active and g.scrap==before,"no duplicate daily payout")
	rescue.start()
	var next_id=rescue.crew.safety.id
	ok(next_id!=id and rescue.crew.safety.grace==0.,"clean rescue on replay")
	w.travel(201)
	ok(not rescue.active and not safety.actors.has(next_id),"travel clears escort")
	await frames(32)
	if not life.actors.is_empty():
		var local=life.actors.values()[0]
		var start=local.node.position
		safety.panic(local,start+Vector3.RIGHT*3.)
		safety.tick(local,.04)
		ok(safety.busy(local) and life.detect()!=local.row.id,"no casual talk while fleeing")
		local.safety.fear=.02
		for i in 100:safety.tick(local,.03)
		ok(not safety.busy(local) and local.node.position.distance_to(start)<.18,"return to routine after all clear")
