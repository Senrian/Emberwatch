extends "res://scripts/cedar_check.gd"
const Isles = preload("res://scripts/light_isles.gd")
var watch
var boat

func run(game):
	g = game
	w = g.frontier
	if g.mode=="islandshots":await g.snapshot("title")
	g.reset_game("range")
	w.travel(Isles.FIRST)
	watch = w.isles
	boat = w.boat
	h = w.hearth
	await frames(14)
	if g.mode=="islandshots":
		await shots()
		g.get_tree().quit()
		return
	ok(g.player.is_on_floor() and boat.nearby(),"first landing")
	key(KEY_M)
	key(KEY_D)
	ok(watch.chart and g.page=="atlas","light chart")
	key(KEY_2)
	ok(g.page=="" and watch.nearby()==1,"chart landing")
	g.reset_game("range")
	ok(watch.lights==0 and watch.race.best==0.,"clean game")
	for i in Isles.NAMES.size():
		w.travel(Isles.FIRST+i)
		await frames(18)
		ok(boat.nearby() and g.player.is_on_floor(),"pier %d"%i)
		ok(w.fish.near()==Isles.FIRST+i,"fish from pier %d"%i)
		# Follow the centre of the real walkway. No teleports across the shore.
		g.simulate_buttons = [KEY_W, KEY_SHIFT]
		for frame in 1100:
			if watch.at_console(i):break
			await g.get_tree().physics_frame
		g.simulate_buttons = []
		await frames(10)
		ok(watch.at_console(i) and not w.in_water,"walk up from boat %d "%i+str(g.player.position))
		if not watch.at_console(i):place(Isles.shore(i)+Vector3(0,.12,10.))
		solve(i)
	g.set_physics_process(false)
	g.reset_game("range_load")
	ok(watch.lights==7 and watch.art.rotors.all(func(p):return p.visible),"lamp progress survives save and reload")
	var ports = boat.SEA + Isles.BERTHS.keys()
	for a in ports:
		for z in ports:
			if a!=z:sail(a,z)
	check_race()
	check_apollo()
	check_display()
	print("ISLAND_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)

func solve(i):
	var before = g.scrap
	key(KEY_E)
	ok(watch.panel==i and watch.playing,"start listening "+str(i))
	if watch.panel<0:return
	key(KEY_1)
	ok(watch.answered==0,"ignore input during playback")
	watch.signal_step(15.)
	key(KEY_1 if i>0 else KEY_2)
	ok(watch.playing and watch.answered==0 and not watch.lit(i),"wrong input plays again")
	key(KEY_R)
	for n in Isles.SIGNALS[i]:
		watch.signal_step(.001)
		ok(watch.flash==n,"visual cue "+str(n))
		watch.signal_step(watch.cfg.flash_seconds+watch.cfg.pause_seconds-.001)
	watch.signal_step(.01)
	for n in Isles.SIGNALS[i]:key(KEY_1+n-1)
	ok(watch.lit(i) and g.scrap==before+watch.cfg.lamp_parts,"lamp reward %d"%i)
	key(KEY_E)
	key(KEY_E)
	key(KEY_1)
	ok(g.scrap==before+watch.cfg.lamp_parts and watch.panel==i,"revisit without duplicate reward")
	key(KEY_E)

func sail(a,z):
	w.travel(a)
	place(boat.BERTHS[a]+Vector3(-5,1.77,0))
	key(KEY_E)
	if z in Isles.BERTHS:key(KEY_1+z-Isles.FIRST)
	else:boat._set_course(z)
	ok(boat.active and boat.destination==z,"plot %d to %d"%[a,z])
	for n in 8500:
		if boat.destination<0:break
		boat.step(.05)
		if n==120 and a==101 and z==102:
			g.save()
			g.reset_game("range_load")
			ok(boat.active and boat.destination==102,"resume automated voyage")
	ok(boat.anchored and boat._gap(boat.pos,boat.BERTHS[z])<watch.cfg.mooring_m,"arrive %d to %d at "%[a,z]+str(boat.pos))
	key(KEY_E)
	ok(not boat.active,"disembark")

func check_race():
	w.travel(101)
	key(KEY_E)
	var r = watch.race
	key(KEY_J)
	key(KEY_Q)
	ok(r.gate==0 and not boat._assisted(),"manual only")
	var direction = r.forward(0)
	var p = r.LINE[0]
	var outside = direction.orthogonal()*(watch.cfg.gate_half_width_m+1.)
	ok(not r.crossing(p+direction,p-direction),"no reverse score")
	ok(not r.crossing(p-direction+outside,p+direction+outside),"no wide score")
	ok(r.crossing(p-direction,p+direction),"cross between frames")
	key(KEY_J)
	ok(r.gate<0 and r.best==0.,"withdrawal")
	key(KEY_J)
	var before = g.scrap
	# Drive the complete course with the same W, Shift and helm used in play.
	for frame in 13000:
		if r.gate<0:break
		var v = r.LINE[r.gate]-w.xy(boat.pos)
		var delta = wrapf(atan2(-v.x,-v.y)-boat.yaw,-PI,PI)
		g.simulate_buttons = [KEY_W,KEY_SHIFT]
		if absf(delta)>.05:g.simulate_buttons.append(KEY_A if delta>0 else KEY_D)
		boat.step(.05)
		watch.step(.05)
	g.simulate_buttons = []
	ok(r.gate<0 and r.best>0 and r.personal.size()==r.LINE.size(),"manual full course "+str([r.best,r.gate,boat.pos]))
	ok(g.scrap==before+watch.cfg.circuit_parts,"first finish")
	var best = r.best
	g.reset_game("range_load")
	ok(best>0 and watch.race.best==best and watch.race.gate<0,"persistent record, transient attempt")
	watch.restore({})
	ok(watch.lights==0 and r.best==0 and r.personal.is_empty(),"legacy save")

func check_apollo():
	var path = "user://verification_apollo.json"
	var file = FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"configurations":{"emberwatch.islands.gateWidthMeters":"32","emberwatch.islands.flashSeconds":"0","emberwatch.islands.sweepSeconds":"NaN"}}))
	file.close()
	var cfg = preload("res://scripts/apollo.gd").new(path).islands()
	ok(cfg.gate_half_width_m==16. and cfg.flash_seconds>0 and is_finite(cfg.sweep_seconds),"Apollo snapshot, units and invalid data")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func check_display():
	var profile = g.display
	profile.select(profile.Mode.AUTO)
	ok(profile.scale_for(3840*2160)<1. and profile.scale_for(1280*720)==1.,"automatic render budget")
	for frame in 20:profile.sample(1./25.)
	ok(not profile.economy,"ignore transient load")
	for frame in 210:profile.sample(1./25.)
	ok(profile.economy,"sustained load triggers economy")
	for frame in 2200:profile.sample(1./60.)
	ok(not profile.economy,"recover only after stable frames")
	profile.select(profile.Mode.QUALITY)
	for frame in 200:profile.sample(1./20.)
	ok(not profile.economy and profile.scale_for(3840*2160)==1.,"manual quality never changes")
	profile.select(profile.Mode.FAST)
	profile.apply(g)
	ok(g.fast and not g.city.env.ssao_enabled and g.get_viewport().scaling_3d_scale<1.,"fast setting applies to gameplay")
	profile.select(profile.Mode.AUTO)
	profile.apply(g)

func shots():
	g.set_physics_process(false)
	g.cheats[2]=true
	w.weather.override_mode = 2
	watch.restore({"lights":7})
	watch.step(.01)
	var c = Isles.shore(0)
	await picture("isles",c+Vector3(19,16,91),c+Vector3(0,7,5),17.59,44.)
	if not OS.has_feature("template"):
		g.get_viewport().get_texture().get_image().save_jpg("res://assets/prints/journey5.jpg",.94)
	await picture("pier",c+Vector3(0,2.,65),c+Vector3(0,7,0),17.91,56.)
	await picture("east",Isles.shore(2)+Vector3(-59,18,86),Isles.shore(2)+Vector3(0,10,0),18.21,58.)
	watch.restore({})
	place(c+Vector3(0,.06,10.9))
	key(KEY_E)
	watch.signal_step(.12)
	await picture("signal",c+Vector3(0,1.67,10.9),c+Vector3(0,1.2,8),17.88,65.,true)
	watch.close()
	w.open_map()
	key(KEY_D)
	await g.snapshot("seachart")
	g.menu("")
	watch.restore({"lights":7})
	w.go_to_pier(0)
	key(KEY_E)
	key(KEY_J)
	g.simulate_buttons=[KEY_W,KEY_SHIFT]
	for j in 75:
		boat.step(.05)
		watch.step(.05)
	g.simulate_buttons=[]
	g.msg_time=0
	g.hud_hidden=false
	w.shoreline.step(.05)
	await g.snapshot("slalom")
	w.hour=21.3
	w.land.light(w.hour,boat.pos.x,boat.pos.z,boat.pos.y)
	w.shoreline.step(.05)
	g.hud_hidden=true
	g.simulate_buttons=[KEY_W,KEY_SHIFT]
	for j in 90:boat.step(.05)
	g.simulate_buttons=[]
	await g.snapshot("nocturne")
	var start = Time.get_ticks_usec()
	for frame in 90:
		boat.step(1./60.)
		await RenderingServer.frame_post_draw
	var seconds = (Time.get_ticks_usec()-start)*.000001
	print("SEA_RENDER ",g.get_window().size," 90 frames / ",seconds," seconds, ",90./seconds," fps (render only)")
	# Include player, weather, camera and world simulation in a second sample.
	g.hud_hidden=false
	g.cheats[2]=false
	g.set_physics_process(true)
	for mode in [g.display.Mode.QUALITY,g.display.Mode.FAST]:
		g.display.select(mode)
		g.display.apply(g)
		await frames(30,[KEY_W,KEY_SHIFT])
		g.simulate_buttons=[KEY_W,KEY_SHIFT]
		start=Time.get_ticks_usec()
		for frame in 180:await RenderingServer.frame_post_draw
		seconds=(Time.get_ticks_usec()-start)*.000001
		print("SEA_PLAY ",g.display.LABELS[mode]," ",g.get_window().size," 180 frames / ",seconds," seconds, ",180./seconds," fps (sailing with physics, HUD and weather)")
	g.simulate_buttons=[]
