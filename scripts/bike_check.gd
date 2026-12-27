extends "res://scripts/cedar_check.gd"

func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	w.travel(31)
	await frames(5)
	var b=w.bike
	var home=Vector3(-1176.,75.15,2503.)
	place(home)
	key(KEY_8)
	ok(b.called and b.nearby(),"summon beside rider")
	key(KEY_I)
	ok(g.page=="pack" and g.camp.packs.source=="bike","pannier inventory")
	var n=g.camp.d.pack[0]
	g.camp.action("war_load")
	ok(g.camp.d.pack[0]==0 and b.cargo[0]==n+4,"load full stack")
	g.camp.action("war_unload")
	ok(g.camp.d.pack[0]==n+4 and b.cargo[0]==0,"unload")
	g.camp.d.pack[8]=400
	g.camp.packs.selected=8
	g.camp.action("war_load")
	ok(b.weight()<=180.001 and b.weight()>179.13 and b.cargo[8]+g.camp.d.pack[8]==400,"mass limit, conservation")
	g.camp.action("war_unload")
	ok(g.camp.d.pack[8]==400-b.cargo[8],"personal capacity")
	key(KEY_ESCAPE)
	key(KEY_E)
	ok(w.riding() and b.active and not g.arms.visible and b.rig.hands.visible,"cockpit")
	b.yaw=-PI*.5
	await frames(53,[KEY_W])
	ok(b.speed>9. and g.cam.global_position.distance_to(b.pos)<1.8,"drive and camera")
	ok(b.tracks.marks.multimesh.visible_instance_count>0 or b.terrain==4,"rear tire contact or hardstand")
	key(KEY_E)
	ok(b.active,"no bail at speed")
	key(KEY_F)
	ok(not b.beam,"headlight")
	w.motion(Vector2(20,25))
	ok(b.look<0 and b.pitch<-.21,"head tracking")
	key(KEY_M)
	ok(g.page=="atlas" and b.paused,"map pauses")
	key(KEY_ESCAPE)
	var count=b.cargo[8]
	var spot=b.pos
	g.skills=[2,3,1,4]
	g.save()
	g.reset_game("range_load")
	await frames(2)
	ok(b.active and b.pos.distance_to(spot)<.5 and b.speed==0 and b.cargo[8]==count,"restore in saddle stopped and laden")
	ok(g.skills.size()==12 and g.skills[3]==4 and g.skills[11]==0,"legacy four trait save")
	var capacity=g.camp.packs.limit()
	g.skill_pts=19
	for i in 11:g.train(5)
	ok(g.skills[5]==10 and g.skill_pts==0 and is_equal_approx(g.camp.packs.limit(),capacity+15.),"advanced training and cost")
	key(KEY_E)
	ok(not b.active and g.arms.visible,"step off")
	place(Vector3(1986,-8.,1355))
	b.pos=g.player.position
	b.pos.y=b.surface(b.pos)
	b.yaw=PI
	b.mount()
	g.simulate_buttons=[KEY_W,KEY_SHIFT]
	for j in 300:b.step(1./60.)
	print("BIKE ",b.pos,"  km/h ",b.speed*3.6," wet ",b.floating)
	ok(b.speed>74. and b.pos.z>1550 and b.floating,"all terrain, 270 km/h over water")
	b.yaw=-PI*.5
	for j in 95:b.step(1./60.)
	ok(b.pos.x>2032. and b.speed>1.,"former east boundary crossed")
	b.pos=Vector3(4022.,-8.,2468.)
	b.yaw=-PI*.5
	g.yaw=b.yaw
	for j in 94:b.step(1./60.)
	ok(b.pos.x>4056. and b.speed>1.,"cross east atlas seam")
	b.pos=Vector3(20406.,-8.,6048.)
	b.yaw=-PI*.5
	g.yaw=b.yaw
	for j in 94:b.step(1./60.)
	ok(b.pos.x<20440. and b.pos.x>=20436. and b.speed<1.,"world edge")
	# Offset the test from the map edge. Look through the PI seam, turn
	# without A/D and verify that looking around does not steer the bike.
	b.pos=Vector3(1800.,-8.,1324.)
	b.speed=19.
	b.look=0.
	b.yaw=PI-.09
	var initial=b.pos
	g.simulate_buttons=[KEY_W]
	b.aim_head(Vector2(-258./g.sens,0),false)
	var bearing=b.yaw+b.look
	b.step(1./60.)
	ok(b.look>.4 and absf(angle_difference(bearing,g.yaw))<.001,"bounded turn keeps world view")
	for i in 65:b.step(1./60.)
	ok(absf(angle_difference(b.yaw,bearing))<.003 and b.pos.x>initial.x+6.,"front wheel follows across wrap")
	var course=b.yaw
	b.aim_head(Vector2(400./g.sens,0),true)
	ok(b.glance<-.8,"independent glance")
	for i in 33:b.step(1./60.)
	ok(absf(angle_difference(course,b.yaw))<.003 and absf(b.glance)<.01,"glance release never steers")
	b.speed=0.
	b.aim_head(Vector2(300./g.sens,0),false)
	g.simulate_buttons=[]
	for i in 6:b.step(1./60.)
	ok(b.yaw==course or absf(angle_difference(course,b.yaw))<.003,"no pivot when parked")
	key(KEY_8)
	ok(b.look==0. and b.glance==0.,"recenter steering")
	var r=w.rivers
	for sign_dir in [-1,1]:
		b.pos=r.BRIDGE+Vector3(0.,0.,26.*sign_dir).rotated(Vector3.UP,r.YAW)
		b.pos.y=b.surface(b.pos)
		b.yaw=r.YAW+(PI if sign_dir<0 else 0.)
		b.vertical=0.
		b.speed=0.
		g.simulate_buttons=[KEY_W]
		var center=false
		for j in 211:
			b.step(1./60.)
			var local=(b.pos-r.BRIDGE).rotated(Vector3.UP,-r.YAW)
			if absf(local.z)<.45 and absf(local.y)<.065 and not b.floating:center=true
			if local.z*sign_dir< -24.:break
		print("RIDE BRIDGE ",b.pos,"  ",b.terrain)
		ok(center and (b.pos-r.BRIDGE).rotated(Vector3.UP,-r.YAW).z*sign_dir< -24.,"bridge approach deck exit "+str(sign_dir))
		g.simulate_buttons=[KEY_SPACE]
		for j in 7:b.step(1./60.)
		ok(b.rig.stop_level>.51,"brake dive")
	g.simulate_buttons=[]
	w.travel(24)
	ok(not b.active and not b.rig.hands.visible and b.cargo[8]==count,"unmount fast travel, retain cargo")
	await frames(3)
	check_wall()
	for gate in w.ridge.gates:
		place(gate.ground+Vector3(0,.24,11.))
		await frames(69)
		ok(gate.open and gate.node.position.y>gate.base.y+5.,"authorised passage")
		place(gate.ground+Vector3(0,.24,-26.))
		await frames(67)
		ok(not gate.open and gate.node.position.distance_to(gate.base)<.2,"automatic closure")
	place(w.ridge.PASS+Vector3(-5.,.02,11.))
	await frames(55)
	ok(w.ridge.gap>.98 and w.ridge.unlocked,"cedar road open under patrol deck")
	place(w.ridge.PASS+Vector3(12.,1.,-26.))
	await frames(55)
	ok(w.ridge.gap<.01 and not w.ridge.unlocked,"cedar defence closed")
	check_wall()
	print("BIKE_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)

func check_wall():
	var ray=PhysicsRayQueryParameters3D.new()
	ray.collision_mask=1
	ray.exclude=[w.land.geo.get_rid()]
	var missing=[]
	var high=0.
	for x in range(-4055,4056,2):
		var z=w.ridge.line(x)
		var y=w.height(x,z)
		ray.from=Vector3(x,y+1.,z+13.)
		ray.to=Vector3(x,y+1.,z-13.)
		if g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():missing.append(x)
		high=maxf(high,absf(w.ridge.crest(x)-w.ridge.crest(x+2.)))
	print("RIDGE GAP ",missing.size()," sample ",missing.slice(0,16)," peak delta per 2m ",high)
	ok(missing.is_empty(),"continuous wall")
