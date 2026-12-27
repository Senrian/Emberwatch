extends RefCounted
var g
var w
var s
var count=0
var faults=0
var bounds=preload("res://scripts/range_limits.gd")
const Stops=preload("res://scripts/sun_stops.gd")

func ok(test,name):
	count+=1
	if not test:
		faults+=1
		print("FAIL ",name)

func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func frames(n):
	for i in n:await g.get_tree().physics_frame

func run(game):
	g=game
	w=g.frontier
	if g.mode=="sunshots":await g.snapshot("suntitle")
	g.reset_game("range")
	g.cheats[0]=true
	g.cheats[2]=true
	g.menu("home")
	g.playing=false
	press(KEY_U)
	await frames(12)
	s=w.sunroad
	ok(w.enabled and s!=null and g.player.position.distance_to(Stops.LIST[0][1])<1.,"U starts at the island")
	g.cheats[0]=true
	g.cheats[2]=true
	w.east.atlas.world.clear_pin()
	s.restore({})
	if g.mode=="sun":
		w.travel(201)
		await frames(6)
	if g.mode=="sunshots":await photos()
	elif g.mode=="journeys":await journeys()
	elif g.mode=="paved":await scenic()
	else:
		await tests()
		ok(count>=133,"entire road test completed")
	print("SUN_TESTS_COMPLETE ",count," failures ",faults)
	g.get_tree().quit(1 if faults else 0)

func tests():
	var m=w.east.atlas.world
	press(KEY_M)
	press(KEY_7)
	print("SUNMAP ",g.page," ",m.tab," ",m.current()," ",m.rows.size())
	ok(g.page=="atlas" and m.tab==8 and m.current()==301 and m.rows.size()==17,"select road tab")
	press(KEY_SPACE)
	ok(m.target_id()==301,"road stamp waypoint")
	press(KEY_ENTER)
	await frames(16)
	ok(g.player.position.distance_to(w.point(301))<1.5,"reach from atlas")
	var last=w.Sun.LIST.size()
	for i in last:
		w.travel(301+i)
		await frames(9)
		var q=w.Sun.LIST[i][1]
		ok(g.player.is_on_floor() and g.player.position.distance_to(q)<.5,"solid station "+str(i))
		ok(w.weather.snow(q)<.01 and bounds.contains(q,30.),"warm district "+str(i))
		ok(s.groups.has(i) and s.groups[i].visible and s.groups[i].get_child_count()>3,"monument "+str(i))
		var p=s.signs[i]
		g.player.position=p+p.direction_to(q)*1.42+Vector3.UP*.18
		await frames(8)
		var before_stamp=g.scrap
		press(KEY_E)
		ok(g.scrap==before_stamp+14,"first visit pays once "+str(i))
		ok(s.stamps.has(301+i),"station stamp "+str(i))
		var scrap=g.scrap
		press(KEY_E)
		ok(g.scrap==scrap,"one time bonus "+str(i))
	w.travel(308)
	var tower=s.groups[7]
	g.player.position=tower.to_global(s.watch.FOOT)
	await frames(5)
	press(KEY_E)
	await frames(13)
	ok(g.player.is_on_floor() and tower.to_local(g.player.position).y>32.,"lighthouse gallery")
	await frames(145)
	ok(s.watch.studied,"watch mother and calf")
	g.save()
	g.reset_game("range_load")
	await frames(7)
	ok(s.stamps.size()==17 and s.seen.size()==17,"persist stamps")
	ok(s.watch.studied and tower.to_local(g.player.position).y>32.,"save on viewing deck")
	press(KEY_E)
	await frames(9)
	ok(g.player.is_on_floor() and g.player.position.distance_to(tower.to_global(s.watch.FOOT))<.52,"lighthouse return")
	var bike=w.bike
	w.travel(301)
	await frames(8)
	press(KEY_8)
	press(KEY_E)
	ok(bike.active and not bike.floating,"summon and mount")
	press(KEY_H)
	print("CRUISE ",bike.cruise.route," yaw ",bike.yaw)
	ok(bike.cruise.route==0,"passive cruise on ring")
	await frames(215)
	ok(bike.cruise.route==0 and bike.speed>17. and bike.cruise.gap<1.3,"cruise follows shore")
	bike.aim_head(Vector2(340,10),false)
	await frames(16)
	ok(bike.cruise.route==0 and absf(bike.look)>.15,"free camera")
	press(KEY_A)
	ok(bike.cruise.route<0,"manual override")
	press(KEY_H)
	g.simulate_buttons=[KEY_SPACE]
	await frames(70)
	ok(bike.speed<.01 and bike.cruise.route==-1,"brake cancels")
	g.simulate_buttons=[]
	bike.stop()
	# Probe every road segment against actual colliders with the bike's
	# ray query. Update the vegetation and physics window along the route.
	g.set_physics_process(false)
	for i in 8:
		var line=s.lines[i]
		var side=Vector3.ZERO
		var hits=0
		var samples=0
		var total=.0
		var max_slope=.0
		for j in line.size()-1:
			var pos=Vector3(line[j].x,31.,line[j].y)
			var dest=Vector3(line[j+1].x,31.,line[j+1].y)
			pos.y=bike.surface(pos)
			dest.y=bike.surface(dest)
			var heading=pos.direction_to(dest)
			max_slope=maxf(max_slope,absf(heading.y))
			total+=pos.distance_to(dest)
			if j%12==0:
				s.stream(pos)
				w.land.sun.contact(w.land,line[j])
				w.trees.step(pos,false)
				await g.get_tree().physics_frame
			side=heading.cross(Vector3.UP)*1.71
			for off in [Vector3.ZERO,side,-side]:
				samples+=1
				if bike._blocked(pos+off+Vector3.UP*.69,dest+off+Vector3.UP*.69):
					if hits<3:
						print("BLOCK ",i," ",j," ",pos," lane ",off," obstacle ",g.ray(pos+off+Vector3.UP*.69,heading,pos.distance_to(dest)).get("position"))
					hits+=1
		print("RIDE ",i," ",roundi(total)," m / ray checks ",samples," blocked ",hits," grade ",max_slope)
		ok(hits==0,"continuous clearance "+str(i))
		ok(max_slope<.218,"grade "+str(i))
	w.travel(301)
	g.set_physics_process(true)
	await frames(7)

func scenic():
	var bike=w.bike
	w.travel(301)
	await frames(5)
	g.set_physics_process(false)
	var total=.0
	var clear=0
	g.simulate_buttons=[KEY_SHIFT]
	for run in 2*(s.lines.size()-7):
		var j=7+run/2
		var line=s.lines[j].duplicate()
		if run%2:line.reverse()
		var start=Vector3(line[0].x,1000.,line[0].y)
		start.y=bike.surface(start)
		var target=line[line.size()-1]
		var axis=line[0].direction_to(line[1])
		bike.pos=start
		bike.called=true
		bike.yaw=atan2(-axis.x,-axis.y)
		bike.mount()
		w.east.prime()
		w.east.atlas.world.clear_pin()
		await frames(2)
		bike.cruise.start()
		var actual=bike.cruise.route
		var peak=.0
		var water=0
		var length=.0
		var initial=actual
		for step in 10000:
			if bike.cruise.route<0:break
			if step%42==0:
				w.trees.step(bike.pos,false)
				w.land.sun.contact(w.land,w.xy(bike.pos))
				w.land.east.contact(w.land,w.xy(bike.pos))
				w.land.marches.contact(w.land,w.xy(bike.pos))
				w.land.ibera.contact(w.land,w.xy(bike.pos))
				s.stream(bike.pos)
				await frames(1)
			var before=bike.pos
			w.ridge.step(1./30.)
			w.east.guard.step(1./30.)
			if absf(bike.pos.x-3418.)<58. and absf(bike.pos.z+1309.)<80. and step%3==0:await frames(1)
			if absf(bike.pos.x-10112.)<80. and (absf(bike.pos.z-39.)<65. or absf(bike.pos.z-241.)<65.) and step%3==0:
				await frames(1)
			bike.step(1./30.)
			if bike.floating:water+=1
			peak=maxf(peak,bike.cruise.gap)
			length+=before.distance_to(bike.pos)
		var left=w.xy(bike.pos).distance_to(target)
		if initial==j and left<4. and water==0 and peak<6.:clear+=1
		else:
			var hit=g.get_world_3d().direct_space_state.intersect_ray(bike.query)
			if hit:
				var piece=hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
				print("HIT ",hit.collider.get_path()," at ",hit.position," shape ",hit.shape," origin ",piece.global_position," scale ",piece.global_basis.get_scale()," dim ",piece.shape.get("size")," from ",bike.query.from," to ",bike.query.to)
			print("MISS ",s.keys.get(j,"bridge")," ",j," chose ",actual," gap ",peak," water ",water," left ",left," pos ",bike.pos," idx ",bike.cruise.index)
		total+=length
		bike.stop()
	g.simulate_buttons=[]
	g.set_physics_process(true)
	print("PAVED ",clear," / ",2*(s.lines.size()-7)," km ",total*.001)
	ok(clear==2*(s.lines.size()-7) and clear>40,"all paved routes")
	w.travel(301)
	await frames(3)

func at_counter(i):
	g.player.position=s.groups[i].to_global(Vector3(3.16,.3,-5.66))
	g.player.velocity=Vector3.ZERO
	await frames(6)
	ok(s.post.place(s)==i,"at postal counter "+str(i))
	ok(w.relay.safe(g.player.position),"inn inside patrol perimeter "+str(i))

func courier():
	var b=w.bike
	var m=w.east.atlas.world
	for i in [0,8,15]:
		w.travel(301+i)
		await at_counter(i)
		g.health=47.
		press(KEY_E)
		ok(g.health>80.,"meal at "+str(i))
		var hp=g.health
		press(KEY_E)
		ok(g.health<=hp+.1,"one meal per day "+str(i))
		press(KEY_G)
		var goal=s.post.LIST[i][0]
		ok(s.post.sender==i and m.target_id()==301+goal,"accept delivery "+str(i))
		if i==0:
			g.save()
			g.reset_game("range_load")
			await frames(5)
			ok(s.post.sender==0 and s.post.required>1800.,"parcel persisted")
			w.travel(309)
			await at_counter(8)
			press(KEY_E)
			ok(s.post.sender==0 and s.post.contract==0,"warp cannot forge receipt")
			w.travel(301)
			await at_counter(0)
			press(KEY_G)
		g.player.position=Stops.LIST[i][1]+Vector3.UP*.23
		await frames(10)
		press(KEY_8)
		press(KEY_E)
		press(KEY_H)
		ok(b.active and b.cruise.destination==301+goal,"parcel navigation "+str(i))
		g.set_physics_process(false)
		g.simulate_buttons=[KEY_SHIFT]
		for j in 18000:
			if b.cruise.route<0:break
			if j%60==0:
				w.trees.step(b.pos,false)
				w.land.sun.contact(w.land,w.xy(b.pos))
				s.stream(b.pos)
				await frames(1)
			b.step(1./30.)
			s.post.step(s,1./30.)
		g.simulate_buttons=[]
		print("POST ",i," delivered to ",goal," / ",roundi(s.post.ride)," m, ",roundi(s.post.route_time)," s")
		ok(s.post.ride>=s.post.required and b.pos.distance_to(Stops.LIST[goal][1])<4.,"real distance credited "+str(i))
		b.stop()
		g.set_physics_process(true)
		await frames(34)
		await at_counter(goal)
		press(KEY_E)
		ok(s.post.sender==-1 and s.post.done.has(i) and s.post.best.has(i),"hand off "+str(i))
	ok(s.post.contract==3 and s.post.done.has(-1),"three seals")

func journeys():
	var bike=w.bike
	var atlas=w.east.atlas.world
	var nav=s.navigation
	await courier()
	var connected=0
	for a in 17:
		for b in 17:
			if a==b:continue
			var line=nav.plan(Stops.point(a),301+b)
			if line.size()>1 and line[0]==Stops.point(a) and line[line.size()-1]==Stops.point(b) and nav.length>1200.:connected+=1
	print("LINKS ",connected," / 272  graph ",nav.graph.get_point_count()," vertices")
	ok(connected==272,"all directed stop pairs")
	g.set_physics_process(false)
	g.simulate_buttons=[KEY_SHIFT]
	for route in [[0,6],[5,9],[1,8],[3,12],[0,-1],[13,7],[11,4],[7,14],[16,2],[15,0]]:
		w.travel(301+route[0])
		atlas.clear_pin()
		if route[1]>=0:
			atlas.select(301+route[1])
			atlas.track()
		await frames(2)
		press(KEY_8)
		press(KEY_E)
		press(KEY_H)
		var auto=bike.cruise
		var closed=route[1]<0
		var target=Stops.point(route[1] if not closed else route[0])
		ok(bike.active and (auto.route==0 if closed else auto.destination==301+route[1]),"automatic navigation "+str(route))
		var travel=.0
		var peak=.0
		var air=.0
		var water=0
		for t in 25700:
			if auto.route<0:break
			if t%61==0:
				w.trees.step(bike.pos,false)
				w.land.sun.contact(w.land,w.xy(bike.pos))
				s.stream(bike.pos)
				await frames(1)
			var prev=bike.pos
			bike.step(1./30.)
			peak=maxf(peak,auto.gap)
			air=maxf(air,bike.pos.y-bike.surface(bike.pos))
			if bike.floating:water+=1
			travel+=prev.distance_to(bike.pos)
			if closed and travel>24000. and w.xy(bike.pos).distance_to(target)<5.:break
		var remaining=w.xy(bike.pos).distance_to(target)
		print("NAV ",route," distance ",roundi(travel)," gap ",snappedf(peak,.01)," remaining ",snappedf(remaining,.01)," speed ",bike.speed," air ",snappedf(air,.01)," water ",water," pos ",bike.pos)
		ok(peak<7. and water==0 and air<2.46,"centreline "+str(route))
		ok(remaining<5. and (travel>24000. if closed else bike.speed==.0 and auto.route==-1),"destination "+str(route))
		bike.stop()
	g.simulate_buttons=[]
	g.set_physics_process(true)
	w.travel(301)
	await frames(4)
	ok(count>=68,"entire navigation test")

func photo(label,at,target,hour):
	var pos=at+Vector3.UP*1.65
	var dir=pos.direction_to(target)
	g.player.position=at
	g.yaw=atan2(-dir.x,-dir.z)
	g.pitch=asin(dir.y)
	g.update_cam()
	w.hour=hour
	w.land.light(hour,at.x,at.z,at.y)
	w.weather.tick(3.)
	g.msg_time=.0
	g.banner_time=.0
	w.land.sun.contact(w.land,w.xy(at),true)
	w.trees.step(at,false)
	for k in 15:
		w.sunroad.step(.06)
		w.trees.step(at,false)
		await g.get_tree().process_frame
	await g.snapshot(label)

func photos():
	g.set_physics_process(false)
	g.hud_hidden=true
	w.weather.override_mode=2
	w.travel(301)
	await frames(8)
	for i in 17:
		w.travel(i+301)
		var q=Stops.LIST[i][1]
		var node=s.groups[i]
		var eye=node.to_global(Vector3(-10.,1.28,42.))
		var target=node.to_global(Vector3(0.,[6.,10.,8.,8.,9.,12.,8.,14.,6.,7.,7.,8.,13.,10.,7.,6.,8.][i],0.))
		await photo("stop%02d"%i,eye,target,[15.1,16.,12.3,9.4,17.13,16.,19.7,18.,13.2,18.,14.,16.,16.,17.6,13.,15.,11.][i])
	var tower=s.groups[7]
	s.watch.phase=.0
	s.watch.move_pair()
	await photo("whale",tower.to_global(s.watch.DECK),tower.to_global(Vector3(6,46.,66)),16.2)
	await photo("beacon",tower.to_global(Vector3(24,6,64)),tower.to_global(Vector3(0,22,0)),18.65)
	w.travel(301)
	await photo("tavern",s.groups[0].to_global(Vector3(1,.24,-1)),s.groups[0].to_global(Vector3(4.5,1.62,-8)),16.1)
	await photo("post",s.groups[0].to_global(Vector3(2.99,.08,-5.93)),s.groups[0].to_global(Vector3(3.15,1.48,-8.65)),17.9)
	await photo("seaway",Vector3(14001,34,3200),Vector3(14492,31,3200),17.)
	w.travel(301)
	g.hud_hidden=false
	press(KEY_M)
	press(KEY_7)
	w.east.atlas.world.select(307)
	press(KEY_SPACE)
	await frames(15)
	await g.snapshot("sunmap")
	w.east.atlas.world.clear_pin()
	press(KEY_ESCAPE)
	w.travel(302)
	press(KEY_8)
	press(KEY_E)
	press(KEY_H)
	g.set_physics_process(true)
	await frames(146)
	await g.snapshot("drive")
