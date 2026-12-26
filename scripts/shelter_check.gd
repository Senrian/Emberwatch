extends "res://scripts/cedar_check.gd"
# Exercises both new structures with the actual player capsule and input
# dispatcher. Saves use the verification slot.
var hut
var post

func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	w.travel(23)
	hut=w.wayhouse
	post=w.lookout
	g.cheats[0]=true
	w.hour=11.
	w.weather.override_mode=2
	await frames(12)
	await construction()
	await station()
	w.travel(0)
	ok(not post.scanning and not hut.previewing and not w.enabled,"no preview or viewfinder survives exit")
	print("SHELTER_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)

func go(q):
	var target=w.xy(q)
	var before=g.player.position
	var start=before
	var count=0
	while target.distance_to(w.xy(g.player.position))>.143 and count<431:
		var dir=target-w.xy(g.player.position)
		g.yaw=atan2(-dir.x,-dir.y)
		g.simulate_buttons=[KEY_W]
		await g.get_tree().physics_frame
		count+=1
		if count%30==0:
			if before.distance_to(g.player.position)<.18:break
			before=g.player.position
	g.simulate_buttons=[]
	await frames(6)
	var success=target.distance_to(w.xy(g.player.position))<.23 and g.player.is_on_floor()
	if not success:print("BLOCK ",start," -> ",q," at ",g.player.position)
	return success

func construction():
	place(Vector3(924,w.height(924,157.7)+.21,157.7))
	await frames(26)
	var money=g.scrap
	key(KEY_G)
	await frames(7)
	ok(hut.previewing and not g.arms.visible,"G preview")
	var before=hut.turn
	key(KEY_Q)
	ok(absf(hut.turn-before)>.31,"rotate blueprints")
	key(KEY_ESCAPE)
	ok(not hut.previewing and g.page=="" and g.scrap==money,"cancel no cost")
	key(KEY_G)
	await frames(8)
	ok(hut.valid,"dry site "+hut.reason)
	key(KEY_E)
	await frames(10)
	ok(hut.built and not hut.previewing and g.scrap==money-hut.COST,"pay and build")
	if not hut.built:return
	var main=hut.origin
	ok(main.distance_to(Vector3(924,16.586,147))<.12,"preview matches completed cabin")
	ok(await go(main+Vector3(0,0,4.78)),"walk up foot ramp")
	g.yaw=0.
	key(KEY_E)
	await frames(68)
	ok(hut.cabin.opened("gate"),"open gate")
	ok(await go(main+Vector3(0,0,2.45)),"reach porch")
	g.yaw=0.
	key(KEY_E)
	await frames(68)
	ok(hut.cabin.opened("door"),"open door")
	ok(await go(main+Vector3(0,0,.17)),"reach interior")
	ok(hut.inside(g.player.position) and not hut.safe(g.player.position),"both doors open")
	g.yaw=PI
	key(KEY_E)
	await frames(63)
	ok(hut.cabin.jammed("door") and not hut.safe(g.player.position),"moving door waits for player to step clear")
	ok(await go(main+Vector3(0,0,-.61)),"step back from door")
	await frames(35)
	ok(hut.safe(g.player.position) and w.wildlife._protected(g.player.position),"interior secured")
	ok(await go(main+Vector3(-1.06,0,-1.34)),"walk to kettle")
	g.yaw=.96
	g.camp.d.pack[1]=1
	g.camp.d.pack[2]=0
	hut.water=0.
	var observed=hut._look()
	key(KEY_E)
	ok(hut.pot>0. and g.camp.d.pack[1]==0,"kettle water "+observed)
	g.save()
	g.reset_game("range_load")
	await frames(23)
	ok(hut.built and hut.safe(g.player.position) and hut.pot>0.,"save indoor position, doors and boiling water")
	w.travel(23)
	await frames(20)
	key(KEY_M)
	g.action("wild_house")
	await frames(18)
	ok(hut.inside(g.player.position) and g.player.is_on_floor(),"map return to safe interior")
	ok(hut.built and hut.origin==main,"location persists")
	await frames(450)
	ok(hut.ready and hut.pot<=0.,"kettle ready")
	place(main+Vector3(-1.06,.08,-1.34))
	g.yaw=.96
	g.camp.d.thirst=15.
	await frames(16)
	key(KEY_E)
	ok(not hut.ready and g.camp.d.thirst>=68.,"drink tea")
	place(main+Vector3(-1.38,.08,2.89))
	g.yaw=.45
	await frames(16)
	key(KEY_E)
	ok(hut.level==1 and hut.cabin.sentries.size()==2,"workbench rear gun")
	w.travel(23)
	await frames(12)
	place(main+Vector3(-1.58,-hut.drop+.18,6.93))
	await frames(20)
	var scraps=g.scrap
	var refund=hut._refund()
	key(KEY_E)
	ok(hut.built and hut.confirm>0,"two-stage packing")
	key(KEY_E)
	ok(not hut.built and g.scrap-scraps==refund and refund==77,"refund paid cost only")
	g.save()
	g.reset_game("range_load")
	await frames(13)
	ok(not hut.built,"removed cabin stays packed")

func station():
	key(KEY_M)
	g.action("wild_select_24")
	g.action("wild_warp")
	await frames(21)
	ok(w.nearest==24 and g.player.is_on_floor(),"arrive by stairway")
	var center=post.origin
	for row in [[-6.19,-10.51,9.442],[-6.19,-7.34,9.442],[7.21,-7.34,13.46],[7.21,-4.361,13.46],[2.415,-4.361,13.46]]:
		var q=center+Vector3(row[0],row[2],row[1])
		var pass_step=await go(q)
		ok(pass_step and absf(g.player.position.y-q.y)<.17,"station stair "+str(row))
		if not pass_step:return
	key(KEY_E)
	await frames(72)
	ok(post.lodge.door_open,"sliding door")
	ok(await go(center+Vector3(2.415,13.46,.01)),"enter lookout")
	ok(await go(center+Vector3(-2.1,13.46,.01)),"reach telescope")
	ok(post.sheltered(),"stove warmth")
	g.scrap=40
	key(KEY_E)
	ok(post.lodge.live and g.scrap==28,"repair radio")
	key(KEY_E)
	await frames(81)
	ok(post.lodge.window_open,"open view")
	key(KEY_E)
	await frames(9)
	ok(post.scanning and w.binoculars and not g.arms.visible,"telescope mode")
	key(KEY_T)
	await frames(3)
	ok(not post.scanning and w.photo.active and not w.binoculars,"switch scope to camera")
	key(KEY_T)
	await frames(4)
	key(KEY_E)
	await frames(12)
	g.yaw=post._bearing
	g.pitch=post._pitch
	g.update_cam()
	await frames(100)
	ok(post._ready_to_send(),"hold signal")
	key(KEY_E)
	ok(not post.scanning and post.reports==1 and g.scrap==50,"call in forest fire")
	g.save()
	g.reset_game("range_load")
	await frames(13)
	ok(post.reports==1 and post.lodge.live and post.lodge.window_open and not post.scanning,"restore lookout and reward")
