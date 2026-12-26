extends "res://scripts/cedar_check.gd"
var shop
var c

func run(game):
	g=game
	w=g.frontier
	o=w.outpost
	g.reset_game("range")
	w.travel(19)
	h=w.hearth
	shop=h.trades
	c=h.center
	await frames(8)
	if g.mode=="trades":
		await album()
		g.get_tree().quit()
	else:
		await inspect()
		print("TRADE_TESTS_COMPLETE ",total," failures ",failures)
		g.get_tree().quit(1 if failures else 0)

func snapshot(name):
	for i in 5:await RenderingServer.frame_post_draw
	var image=g.get_viewport().get_texture().get_image()
	image.save_png(g.screenshot_path.path_join(name+".png"))
	print("SHOT ",name,"  draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"  primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"  GPU MB ",roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.))

func picture(title,from,look,hour,fov=66.,ui=false):
	g.hud_hidden=not ui
	g.msg_time=0
	g.banner_time=0
	place(from-Vector3.UP*1.65)
	aim(look)
	w.hour=hour
	g.cam.fov=fov
	w.locate()
	w.trees.step(g.player.position,false)
	w.places.step(.12)
	w.land.light(hour,from.x,from.z,from.y)
	w.weather.tick(4.)
	for i in 16:h.step(.052)
	await snapshot(title)

func album():
	g.set_physics_process(false)
	g.cheats[2]=true
	shop.plans()
	for i in 4:shop.construct(i)
	g.menu("")
	for i in 3:o.action("post_make"+str(i))
	w.weather.override_mode=1
	for r in shop.rooms:
		var f=r.frame
		await picture("room"+str(r.index),f*Vector3(-1.19,1.71,2.51),f*Vector3(.41,1.41,-1.52),17.5,74.)
		if r.index in [0,1,4,5]:
			await picture("detail"+str(r.index),f*Vector3(-.51,1.68,-.03),f*Vector3(.14,1.156,-1.47),16.7,55.)
	var dining=shop.rooms[1].frame
	await picture("keeper",dining*Vector3(.16,1.75,-.43),dining*Vector3(.76,1.5,-2.2),17.68,48.)
	await picture("table",dining*Vector3(-.714,1.57,.065),dining*Vector3(-2.38,1.23,1.72),17.31,60.)
	await picture("workshop",shop.rooms[0].frame*Vector3(1.91,1.61,2.53),shop.rooms[0].frame*Vector3(-.21,1.15,-1.44),15.7,66.)
	await picture("doorstep",dining*Vector3(1.11,1.74,7.96),dining*Vector3(0,1.95,3.13),18.19,62.,true)
	await picture("supper",dining*Vector3(.32,1.78,-.011),dining*Vector3(.1,1.1,-1.38),18.26,68.,true)
	shop.plans()
	await snapshot("blueprint")
	g.menu("")
	var r=c+h.HOUSE
	await picture("lodge",r+Vector3(3.23,1.58,2.63),r+Vector3(-2.03,1.14,-.51),17.88,69.)
	await picture("warm",r+Vector3(1.29,1.31,-1.21),r+Vector3(-3.97,1.22,.51),19.,59.)
	await picture("lounge",r+Vector3(-2.42,1.63,3.54),r+Vector3(1.7,1.29,-1.34),16.6,69.)
	await picture("embankment",c+Vector3(4.53,1.98,-19.59),c+Vector3(-2.,4.53,-29.35),18.03,59.)
	await picture("telescope",c+Vector3(3.61,6.78,-28.38),c+Vector3(0,7.34,-31.68),22.,65.)
	w.weather.override_mode=2
	await picture("kitchen",dining*Vector3(3.22,1.64,-.33),dining*Vector3(-1.,1.41,2.88),18.29,69.)
	await picture("firecircle",c+Vector3(.98,1.43,19.76),c+Vector3(-.54,1.17,15.3),18.64,69.)
	await picture("street",c+Vector3(-11.18,1.78,8.62),c+Vector3(-19.65,2.31,-2.01),18.47,66.)
	print("TRADES GALLERY READY")

func aim(at):
	g.cam.look_at(at)
	g.yaw=g.cam.rotation.y
	g.pitch=g.cam.rotation.x
	g.update_cam()
	h.focus()

func goto_local(r,pos,goal):
	place(r.frame*pos)
	aim(r.frame*goal)
	await frames(3)

func job(i):
	var r=shop.rooms[i]
	await goto_local(r,Vector3(0,.22,.02),r.station)
	ok(shop.room==i and shop.option=="work","aim at bench "+str(i))
	key(KEY_E)
	ok(shop.working==i,"operate "+shop.VERBS[i])
	await frames(ceili(shop.DURATION[i]*60.)+5)
	ok(shop.working<0 and shop.stamps & (1<<i) and shop.day[i]==w.night_count,"finish "+str(i))

func inspect():
	var old=g.scrap
	var resident_models={}
	for r in shop.rooms:
		ok(r.face!=null and r.face.get_blend_shape_count()>=6 and r.anim.has_animation("Wave") and r.anim.has_animation("Talk"),"face rig and greeting "+str(r.index))
		resident_models[r.host.scene_file_path]=true
	ok(resident_models.size()==6,"each shop has its own resident model")
	for r in shop.rooms:
		var i=r.index
		var f=r.frame
		await goto_local(r,Vector3(0,.2,4.85),Vector3(0,1.59,3.36))
		ok(h.hot=="shop" and shop.option=="door" and shop.target==i,"door prompt "+str(i))
		var p=f*Vector3(0,1.43,4.85)
		ok(g.ray(p,-f.basis.z,2.) and g.ray(f*Vector3(2.31,1.52,4.6),-f.basis.z,2.),"solid door and glazing "+str(i))
		await frames(17,[KEY_W])
		ok(not r.open and (f.affine_inverse()*g.player.position).z>3.6,"cannot walk through a shut door "+str(i))
		key(KEY_E)
		await frames(38)
		ok(r.open and g.ray(p,-f.basis.z,2.).is_empty(),"door slides clear "+str(i))
		await frames(35,[KEY_W])
		await frames(10)
		var q=f.affine_inverse()*g.player.position
		print("ENTRANCE ",i," ",q)
		ok(shop.room==i and q.z<1.3 and q.z> -1. and g.player.is_on_floor(),"continuous walk in "+str(i))
		await frames(37)
		ok(not r.open and r.slide==0.,"auto closes after entering "+str(i))
		aim(f*r.keeper)
		key(KEY_E)
		ok(shop.option=="talk" and shop.voice.contains(shop.KEEPERS[i]) and r.anim.current_animation=="Talk","resident conversation "+str(i))
		aim(f*Vector3(0,1.69,4.66))
		await frames(19,[KEY_W])
		await frames(6)
		key(KEY_E)
		await frames(37)
		await frames(35,[KEY_W])
		await frames(8)
		q=f.affine_inverse()*g.player.position
		ok(shop.room<0 and q.z>4.6,"walk out "+str(i))
	var r=shop.rooms[0]
	await goto_local(r,Vector3(0,.22,.02),r.station)
	key(KEY_E)
	await frames(11)
	ok(shop.working==0 and not r.tool.transform.is_equal_approx(r.rest),"handsaw moves before commit")
	await frames(15,[KEY_S])
	ok(shop.working<0 and g.scrap==old and shop.boards==0 and r.tool.transform.is_equal_approx(r.rest),"cancel by moving without consuming parts")
	key(KEY_B)
	ok(g.page=="carpentry","indoor build menu")
	g.action("expand_3")
	ok(shop.boards==0 and g.scrap==old and not shop.deck.built,"missing timber prevents construction")
	g.menu("")
	await job(0)
	ok(g.scrap==old-10 and shop.boards==2,"saw and count boards")
	await job(0)
	g.camp.d.hunger=17.
	g.camp.d.thirst=22.
	g.health=44
	await job(1)
	ok(g.health==79 and g.camp.d.hunger>78. and g.camp.d.thirst>55.,"stew nutrition")
	key(KEY_E)
	ok(shop.working<0,"daily pot lock")
	var food=g.camp.d.pack[0]+g.camp.d.stash[0]
	var diner=shop.rooms[1]
	await goto_local(diner,Vector3(2.52,.23,.38),diner.side)
	key(KEY_E)
	key(KEY_E)
	ok(g.camp.d.pack[0]+g.camp.d.stash[0]==food+1,"packed lunch once")
	await job(2)
	g.stamina=88.
	await frames(31,[KEY_W,KEY_SHIFT])
	ok(shop.wax>470 and g.stamina>84. and g.stamina<87.,"wax reduces sprint cost")
	await job(3)
	ok(w.selected==22 and w.viewed==22,"compass selects an undiscovered site")
	var kits=g.kits
	await job(4)
	ok(g.kits==kits+1,"prepare first aid")
	g.camp.d.bleed=true
	g.camp.d.injury=2
	var apothecary=shop.rooms[4]
	await goto_local(apothecary,Vector3(2.52,.23,.38),apothecary.side)
	key(KEY_E)
	ok(not g.camp.d.bleed and g.camp.d.injury==0,"clinic treatment")
	var skills=g.skill_pts
	await job(5)
	ok(shop.stamps==63 and g.skill_pts==skills+1 and g.scrap==old+40 and shop.heat>470.,"survey bonus and heat")
	place(c+Vector3(0,.18,-27.))
	await frames(3)
	shop.plans()
	g.action("expand_3")
	ok(not shop.deck.built and g.scrap==old+40,"construction site occupied")
	g.menu("")
	place(c+Vector3(0,.18,5.1))
	await frames(4)
	key(KEY_B)
	g.action("expand_plans")
	g.action("expand_3")
	g.action("expand_3")
	ok(shop.boards==0 and g.scrap==old and shop.built[3] and shop.deck.built,"deck charged once")
	g.menu("")
	for s in [-1,1]:
		place(c+Vector3(16.78*s,.14,-27.45))
		g.yaw=PI*.5*s
		await frames(5)
		await frames(180,[KEY_W])
		await frames(7)
		print("DECK ",g.player.position-c)
		ok(absf(g.player.position.y-c.y-shop.deck.DECK)<.12,"walk up stairs "+str(s))
	place(c+Vector3(0,5.11,-30.14))
	await frames(5)
	key(KEY_E)
	await frames(27)
	ok(shop.deck.observing and w.binoculars and g.cam.fov<25,"telescope")
	key(KEY_E)
	await frames(4)
	ok(not w.binoculars and not shop.deck.observing,"exit scope")
	place(c+Vector3(.7,.12,-26.))
	await frames(4)
	key(KEY_E)
	ok(shop.deck._bell_time<.1,"bell")
	await job(0)
	await job(0)
	shop.plans()
	for i in 3:g.action("expand_"+str(i))
	g.menu("")
	ok(shop.boards==0 and g.scrap==old-72 and shop.built==[true,true,true,true],"all plans material balance")
	await job(4)
	ok(g.kits==kits+2 and shop.used(4),"herb rack second craft")
	place(c+h.HOUSE+Vector3(-2.59,.21,2.44))
	await frames(6)
	key(KEY_E)
	await frames(6)
	ok(shop.sitting and shop.book and g.cam.position.y<1.35,"reading seat")
	await frames(9,[KEY_W])
	ok(not shop.sitting and g.cam.position.y>1.49,"leave seat with movement")
	await goto_local(apothecary,Vector3(0,.2,.35),apothecary.station)
	g.save(true)
	g.reset_game("manual")
	await frames(5)
	ok(shop.room==4 and shop.built==[true,true,true,true] and shop.deck.built and shop.stamps==63,"manual indoor save restore")
	ok(shop.used(4) and shop.wax>400. and shop.heat>400. and shop.book,"bonuses persist")
	w.advance(24.)
	ok(not shop.used(1) and not shop.used(4),"day change")
	food=g.camp.d.pack[0]+g.camp.d.stash[0]
	await goto_local(diner,Vector3(2.52,.23,.38),diner.side)
	key(KEY_E)
	ok(g.camp.d.pack[0]+g.camp.d.stash[0]==food+2,"window planter grants two lunches")
	await job(5)
	ok(g.skill_pts==skills+1,"no repeated completion bonus")
	place(r.frame*Vector3(.98,.22,-1.61))
	shop.restore({})
	ok(not shop.deck.built and not shop.deck.collision.collision_layer and shop.stamps==0 and shop.boards==0 and shop.seat_shape.disabled,"legacy defaults unbuild")
	ok(g.player.position.distance_to(r.frame*Vector3(0,.24,.77))<.04,"legacy player freed from new furniture")
	g.reset_game("fun")
	w.travel(19)
	await frames(4)
	g.scrap=0
	shop.plans()
	g.action("expand_3")
	ok(shop.deck.built and shop.boards==0 and g.scrap==0,"free construction cheat")
	g.menu("")
	await goto_local(shop.rooms[2],Vector3(2.52,.23,.38),shop.rooms[2].side)
	var ammo=g.ammo[0]
	key(KEY_E)
	key(KEY_E)
	ok(g.ammo[0]==ammo+45,"non campaign depot fallback")
