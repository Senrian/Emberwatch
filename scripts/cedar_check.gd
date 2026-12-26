extends RefCounted
var g
var w
var h
var o
var total=0
var failures=0
func run(game):
	g=game
	w=g.frontier
	o=w.outpost
	g.reset_game("range")
	w.travel(19)
	h=w.hearth
	await frames(6)
	if g.mode=="cedar":
		await gallery()
		g.get_tree().quit()
	else:
		await check()
		print("CEDAR_TESTS_COMPLETE ",total," failures ",failures)
		g.get_tree().quit(1 if failures else 0)

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func ok(test,title):
	total+=1
	if not test:failures+=1
	print("PASS " if test else "FAIL ",title)

func frames(n,buttons=[]):
	g.simulate_buttons=buttons
	for i in n:await g.get_tree().physics_frame
	g.simulate_buttons=[]

func place(p):
	g.player.position=p
	g.player.velocity=Vector3.ZERO
	g.yaw=0.
	g.pitch=0.
	g.update_cam()

func picture(name,from,look,hour,fov=66.,ui=false):
	g.hud_hidden=not ui
	g.arms.visible=false
	g.msg_time=0
	g.banner_time=0
	place(from-Vector3.UP*1.65)
	w.hour=hour
	g.cam.look_at(look)
	g.yaw=g.cam.rotation.y
	g.pitch=g.cam.rotation.x
	g.cam.fov=fov
	w.locate()
	w.trees.step(g.player.position,false)
	w.places.step(.12)
	w.land.light(hour,from.x,from.z,from.y)
	w.weather.tick(4.)
	h.step(.07)
	g.arms.visible=false
	w.pilgrimage.step(.1)
	await g.snapshot(name)

func gallery():
	g.set_physics_process(false)
	g.cheats[2]=true
	w.weather.override_mode=1
	var c=h.center
	var r=c+h.HOUSE
	for i in 3:o.action("post_make"+str(i))
	await picture("cedar_house",c+Vector3(4.62,1.63,5.24),r+Vector3(0,2.66,0),18.32,57.)
	await picture("cedar_street",c+Vector3(-4.31,1.73,23.4),c+Vector3(0,2.65,-9),18.49,65.)
	await picture("cedar_town",c+Vector3(-38.,33.,49.),c,17.47,67.)
	w.weather.override_mode=2
	await picture("cedar_windows",r+Vector3(3.64,1.66,3.38),r+Vector3(-.93,1.66,-1.25),18.11,76.)
	await picture("cedar_fire",r+Vector3(1.82,1.61,2.85),r+Vector3(-3.25,1.34,-1.15),20.64,68.)
	await picture("cedar_bed",r+Vector3(-3.36,1.77,2.65),r+Vector3(2.16,1.37,-1.24),21.5,73.)
	w.hour=21.5
	w.skyray.tick(.01)
	await picture("cedar_sky",c+Vector3(0,1.59,7),c+Vector3(-2,17,-31),21.5,56.)
	g.hud_hidden=false
	g.menu("watch")
	await g.snapshot("cedar_control")
	w.open_map()
	await g.snapshot("cedar_map")
	g.menu("")
	w.travel(1)
	place(Vector3(349,.1,-40))
	var post=Vector3(349,w.height(349,-44),-44)
	o.sentry_at=post
	o.sentry_owned=true
	o.restore_turret()
	await picture("cedar_turret",post+Vector3(-2.42,1.34,-2.63),post+Vector3(0,1.03,0),16.9,49.)
	for i in [20,21,22]:
		w.travel(i)
		var p=w.point(i)
		place(p)
		w.pilgrimage.step(.1)
		w.pilgrimage.interact()
		for t in 90:w.pilgrimage.step(.05)
		await picture("cedar_"+str(i),p+Vector3(4.6,2.45,16),p+Vector3(0,3.32,-3),[18.1,16.23,21.4][i-20])
		var a=p+Vector3(16,0,15)
		place(a+Vector3(0,0,5))
		for j in 30:w.wildlife.step(.045)
		await picture("stag_"+str(i),a+(Vector3(-3.1,1.36,4.7) if i==21 else Vector3(3.2,1.4,5.6)),a+Vector3(0,1.31,0),19.25,49.)
	print("CEDAR GALLERY READY")

func ramparts(c):
	var patrol=w.watchwall
	for side in [-1.,1.]:
		place(c+Vector3(20.214*side,.179,23.525))
		g.yaw=-side*PI*.5
		await frames(12)
		for i in 165:
			if (g.player.position.x-c.x)*side>=30.49:break
			await frames(1,[KEY_W])
		await frames(14)
		var q=g.player.position-c
		ok(patrol.on_walk(g.player.position) and g.player.is_on_floor() and absf(q.y-3.544)<.12 and q.x*side>29.51,"climb town wall "+str(side))
	var prior_kills=o.kills[1]
	var shots=patrol.shots
	var choice=o.escort
	o.escort=0
	g.swarm.spawn(0,0,18.,0.)
	var foe=g.swarm.live.back()
	foe.pos=c+Vector3(55,0,7.026)
	foe.pos.y=w.height(foe.pos.x,foe.pos.z)
	foe.node.position=foe.pos
	foe.alert=true
	foe.speed=.0
	foe.route=Vector3.ZERO
	foe.check=.0
	for i in 40:
		await frames(6)
		if foe.hp<=0:break
	ok(o.kills[1]==prior_kills+1,"single perimeter kill credited")
	ok(patrol.shots>shots and foe.hp<=0,"wall battery stops infected without the drone")
	g.swarm.reset()
	o.escort=choice

func check():
	ok(h.protected(g.player.position),"safe arrival")

	ok(w.found.has(19) and w.found.size()==4,"new settlement waypoint")
	var c=h.center
	var r=c+h.HOUSE
	var wolf=w.wildlife._new(3,c,0,921)
	ok(wolf==null,"deny spawning wild predators within perimeter")
	var before=g.health
	g.wound(50)
	ok(g.health==before,"safe inside perimeter")
	w.spawn_pack(12,true)
	await frames(10)
	var clean=true
	for z in g.swarm.live:
		if h.protected(z.pos):clean=false
	ok(clean,"no forced infected inside")
	g.swarm.reset()
	await ramparts(c)
	place(c+Vector3(0,.12,32.1))
	await frames(65)
	ok(h.gate.position.y-c.y>3.,"gate raises for resident")
	var beast=w.wildlife._new(3,c+Vector3(0,0,38.5),PI,989)
	ok(beast!=null and not w.wildlife._permitted(beast,c+Vector3(0,.0,33.4)),"open gate denies beasts")
	place(r+Vector3(.25,.16,5.25))
	await frames(90)
	ok(h.gate.position.y-c.y<.04,"gate reseals")
	ok(h.hot=="door","entry interaction")
	var block=g.ray(g.player.position+Vector3.UP,Vector3.FORWARD,1.8)
	ok(not block.is_empty(),"door initially solid")
	key(KEY_E)
	await frames(45)
	ok(h.open and g.ray(g.player.position+Vector3.UP,Vector3.FORWARD,1.8).is_empty(),"opening clears doorway")
	await frames(35,[KEY_W])
	ok(h.inside(g.player.position),"walk from porch through door")
	ok(not g.arms.visible,"weapons lowered indoors")
	place(r+Vector3(1.57,.23,2.1))
	await frames(19)
	var footing=g.player.position
	key(KEY_P)
	await frames(49)
	ok(h.tea.seated and g.cam.global_position.distance_to(h.tea.seat_eye)<.02 and not g.arms.visible,"sit and settle by the tea table")
	var prior_hour=w.hour
	await frames(60,[KEY_R])
	ok(fposmod(w.hour-prior_hour,24.)>.247 and g.player.position.distance_to(footing)<.08,"watch the light change from the bench")
	var wick=h.tea.wick
	key(KEY_E)
	await frames(27)
	ok(h.tea.wick==(wick+1)%3 and absf(h.tea.glow-h.tea.LEVELS[h.tea.wick])<.06,"adjust oil lamp")
	key(KEY_T)
	await frames(8)
	ok(w.photo.active and h.tea.seated and g.cam.global_position.distance_to(h.tea.seat_eye)<.03,"camera at seated eye height")
	key(KEY_T)
	key(KEY_SPACE)
	await frames(4)
	ok(not h.tea.seated and not w.photo.active and g.player.position.distance_to(footing)<.08 and absf(g.cam.position.y-1.65)<.02,"stand clear of the bench")
	place(r+Vector3(2.93,.21,1.75))
	await frames(5)
	key(KEY_E)
	ok(g.page=="pack" and g.camp.packs.source=="store","shared supply chest")
	g.menu("")
	place(r+Vector3(2.48,.19,-2.24))
	await frames(4)
	key(KEY_E)
	ok(g.page=="sleep","choose time at bed")
	g.health=61
	g.action("post_sleep2")
	ok(is_equal_approx(w.hour,22.) and g.health==g.maxhp(),"wake healed")
	place(c+Vector3(0,.12,4))
	await frames(3)
	key(KEY_N)
	for i in 62:
		g.cam.look_at(w.skyray.flock[0][0].position)
		w.skyray.tick(.017)
	ok(w.skyray.active and w.skyray.seen,"observe sky rays above the village")
	key(KEY_N)
	place(r+Vector3(-2.76,.21,-.7))
	g.camp.d.hunger=24.
	await frames(4)
	key(KEY_E)
	var food=g.camp.d.hunger
	key(KEY_E)
	ok(food>60. and food==g.camp.d.hunger,"stew once per day")
	key(KEY_B)
	ok(g.page=="watch","build controls inside town")
	var old=g.scrap
	for i in 3:
		g.action("post_make"+str(i))
		g.action("post_make"+str(i))
	ok(o.built==[true,true,true] and g.scrap==old-138,"build all upgrades once")
	g.menu("")
	place(c+Vector3(-10.7,.06,-12.))
	await frames(5)
	var veg=g.camp.d.food
	key(KEY_E)
	key(KEY_E)
	ok(g.camp.d.food==veg+4,"daily greenhouse harvest")
	g.save(true)
	o.built=[false,false,false]
	g.reset_game("manual")
	await frames(3)
	ok(o.built[0] and h.extras[0].visible and o.harvest==w.night_count and w.skyray.seen,"restore upgrades and harvest")
	for i in [20,21,22]:
		w.travel(i)
		place(w.point(i))
		await frames(8)
		key(KEY_E)
		await frames(3)
		ok(i in o.visited,"interact "+w.NAMES[i])
		var loot=g.scrap
		o.discover(i)
		ok(g.scrap==loot,"no duplicate "+str(i))
		var spot=w.point(i)+Vector3(16,0,15)
		place(spot+Vector3(0,0,2.))
		await frames(55)
		var deer=w.wildlife.guide_deer.deer
		if deer:
			place(deer.pos+Vector3(0,.14,1.54))
			await frames(5)
			key(KEY_E)
		ok(w.wildlife.blessed() and w.wildlife.guide_deer.remembered.size()==i-19,"spirit deer "+str(i))
	ok(o.tier==3 and w.wildlife.guide_deer.remaining>290.,"all three blessings")
	g.save()
	g.reset_game("range_load")
	await frames(5)
	ok(o.tier==3 and w.wildlife.blessed() and h.trinkets[2].visible,"reload journal and keepsakes")
	w.travel(1)
	place(Vector3(349,.04,-40))
	await frames(8)
	key(KEY_Q)
	ok(o.escort==2,"escort active sweep")
	var nonhostile=w.wildlife._new(0,Vector3(344,0,-49),0.,730)
	var hp=nonhostile.hp
	g.swarm.spawn(0,0,19.,0.)
	var enemy=g.swarm.live.back()
	enemy.pos=Vector3(349,0,-50)
	enemy.node.position=enemy.pos
	enemy.check=0.
	enemy.route=Vector3.ZERO
	enemy.alert=true
	await frames(104)
	ok(enemy.hp<=0 and o.kills[2]>0,"drone auto kill")
	ok(nonhostile.hp==hp,"escort ignores nonhostile wildlife")
	key(KEY_Q)
	ok(o.escort==0 and not o.drone.visible,"recall drone")
	var budget=g.scrap
	key(KEY_X)
	ok(o.sentry_at!=null and o.fieldgun.node.visible and g.scrap==budget-35,"deploy portable gun at grade")
	if o.sentry_at!=null:
		var origin=o.sentry_at
		g.reset_game("range_load")
		await frames(5)
		ok(o.sentry_at==origin and o.fieldgun.node.visible,"restore portable gun facing")
		g.swarm.spawn(0,0,19.,0.)
		var runner=g.swarm.live.back()
		runner.pos=origin+Vector3.FORWARD*13.
		runner.node.position=runner.pos
		runner.check=0.
		runner.route=Vector3.ZERO
		runner.alert=true
		await frames(148)
		ok(o.sentry_kills>0 and runner.hp<=0,"portable turret real intercept")
		var left=g.scrap
		key(KEY_X)
		ok(o.sentry_at==null and not o.fieldgun.node.visible,"pack turret")
		key(KEY_X)
		ok(o.sentry_at!=null and g.scrap==left,"reposition without extra costs")
	w.travel(12)
	await frames(3)
	key(KEY_J)
	await frames(136)
	ok(w.bastion.active,"manual wall battle")
	key(KEY_O)
	g.action("post_delegate")
	ok(not w.in_battle() and w.bastion.handover_remaining>0.,"transfer local battle")
	key(KEY_O)
	g.action("post_go")
	await frames(3)
	ok(h.protected(g.player.position) and w.bastion.handover_remaining>0.,"leave during delegated watch")
	g.save()
	g.reset_game("range_load")
	ok(w.bastion.handover_remaining>0.,"preserve handover")
	for j in 1020:w.bastion.step(.1)
	ok(w.bastion.delegated_wins+w.bastion.delegated_losses==1,"remote report exactly once")
	place(w.bastion.HOME+Vector3(6,.18,39))
	var pos=g.player.position
	w.bastion.cooldown=0.
	w.bastion.attack_cd=.01
	await frames(3)
	ok(w.bastion.active and not w.in_battle() and g.player.position.distance_to(pos)<.5,"unattended wave does not teleport")
	w.travel(19)
	ok(w.bastion.handover_remaining>0. and h.protected(g.player.position),"automatic delegation on travel")
	g.reset_game("new")
	g.start_wave()
	var shots=g.mag[0]
	for i in 1400:
		o.city_step(.05)
		g.swarm.step(.05)
		if not g.fighting:break
	ok(not g.fighting and g.wave==2 and g.mag[0]==shots and o.kills[0]>0,"automatic perimeter victory without shooting")
	g.action("home")
	key(KEY_O)
	await frames(4)
	ok(g.actual_save==w.slot() and h.protected(g.player.position) and o.tier==3,"title direct to home, preserves expedition")
