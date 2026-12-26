extends "res://scripts/cedar_check.gd"
var r

func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	w.travel(23)
	r=w.rivers
	await frames(24)
	ok(w.nearest==23 and 23 in w.found and w.NAMES.size()==w.land.SITES.size(),"valley in atlas")
	ok(g.player.is_on_floor() and not w.in_water,"dry approach")
	ok(w.land.survey_height(-1227,401)>w.height(-1227,401)+2.,"unmodified forest survey")
	ok(w.land.stream_at(-1227,401) and not w.land.stream_at(-1227,523),"bank/tree exclusion")
	var prev=INF
	var rises=0
	var dry=0
	for j in range(34,2140,3):
		var p=r.station(j)
		if p.y>prev+.001:rises+=1
		prev=p.y
		if p.y<w.height(p.x,p.z)-.01:dry+=1
	ok(not rises,"downhill flow")
	ok(not dry,"continuous bed "+str(dry))
	var floor_error=0.
	var seams=0
	for gx in [-1892,-1792.12,-1791.88,-1704,-1451,-1231,-1011,-768.06,-767.94,-656]:
		for gz in [-307.,-256.11,-255.89,-196.,-36.,280.,474.,511.81,512.08,616.]:
			var y=w.height(gx,gz)
			var hit=g.ray(Vector3(gx,y+.79,gz),Vector3.DOWN,1.57)
			if not hit:seams+=1
			elif hit.collider==w.land.geo:floor_error=maxf(floor_error,absf(hit.position.y-y))
	ok(seams==0 and floor_error<.32,"100 terrain seams  missing %d, max error %.4f"%[seams,floor_error])
	g.yaw=r.YAW-PI
	await frames(261,[KEY_W])
	ok(r.standing_on_bridge(g.player.position) and absf(g.player.position.y-r.BRIDGE.y)<.12,"bridge footfalls "+str(g.player.position))
	ok(not w.in_water and r.depth<.01 and w.fish.near()==-1,"no wading 6 m above water")
	await frames(305,[KEY_W])
	ok((g.player.position-r.BRIDGE).rotated(Vector3.UP,-r.YAW).z>24.,"south abutment "+str(g.player.position))
	g.yaw=r.YAW
	await frames(577,[KEY_W])
	ok((g.player.position-r.BRIDGE).rotated(Vector3.UP,-r.YAW).z< -22.,"north abutment "+str(g.player.position))
	var site=r.station(1588)
	place(site+Vector3.UP*.19)
	await frames(41)
	ok(w.in_water and g.cam.global_position.y>site.y,"swim under trestle "+str(g.player.position))
	var steady=true
	for j in 120:
		await g.get_tree().physics_frame
		steady=steady and w.in_water and g.cam.global_position.y>site.y
	ok(steady,"waterline remains stable through a full bob")
	var bank=Vector3(-1193.5,0.,395.4)
	bank.y=w.height(bank.x,bank.z)+.23
	place(bank)
	await frames(28)
	ok(w.fish.near()==23,"stream fishing "+str(g.player.position))
	key(KEY_Y)
	ok(w.fish.active and w.fish.cast_here.y>62.,"hook targets river height")
	await frames(67)
	ok(w.fish.stage==2 and absf(w.fish.cork.position.y-67.)<1.35,"surface drift "+str(w.fish.cork.position))
	w.fish.calm=w.fish.timer+.18
	await frames(18)
	ok(w.fish.stage==3,"trout takes the hook")
	var before=w.fish.creel
	await frames(1,[KEY_SPACE])
	for n in 660:
		if w.fish.stage!=4:break
		g.simulate_buttons=[KEY_SPACE] if w.fish.line_tension<.62 else []
		await g.get_tree().physics_frame
	g.simulate_buttons=[]
	ok(w.fish.stage==5 and w.fish.creel==before+1 and w.fish.records.has("虹鳟") and w.fish.art.model[2].visible,"reel and land river trout")
	ok(w.fish.spool>0 and w.fish.lever>0 and w.fish.spool>w.fish.lever,"reel gearing")
	key(KEY_Y)
	ok(not w.fish.active,"retrieve rod")
	var base=r.station(1650)
	var across=Vector3(-r.spine[1650*8+5],0.,r.spine[1650*8+4])
	var shoal=base+across*5.
	shoal.y=w.height(shoal.x,shoal.z)+.22
	place(shoal)
	await frames(34)
	var count=g.camp.d.pack[2]
	key(KEY_U)
	ok(g.camp.d.pack[2]==count+1,"collect creek water "+str(g.player.position))
	var old=w.tent_pos
	key(KEY_B)
	ok(w.tent_pos==old,"cannot light a fire in water")
	w.travel(23)
	await frames(14)
	key(KEY_U)
	ok(g.camp.d.pack[2]==count+1,"no water collection on road")
	await mail_route()
	w.travel(23)
	await frames(14)
	g.set_physics_process(false)
	var trail=FileAccess.get_file_as_bytes("res://assets/canyon/whitehart.path.trail").to_float32_array()
	await hike(trail,false)
	await hike(trail,true)
	g.set_physics_process(true)
	w.travel(0)
	ok(not w.enabled and not r.voices[0].playing,"return home and silence falls")
	print("RIVER_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)

func mail_route():
	var post=w.mail
	key(KEY_M)
	key(KEY_R)
	ok(post.chart_open and g.page=="atlas" and post.current==4,"open footchart at bridge")
	key(KEY_RIGHT)
	ok(post.current==5,"browse downstream")
	g.action("wild_chart_back")
	ok(g.page=="atlas" and not post.visited(5),"unvisited posts require discovery")
	g.action("wild_chart_set")
	ok(g.page=="" and post.guide==5 and post.walk_target(w.xy(g.player.position)).distance_to(Vector2(-1219,421))<2.,"mark crossing")
	var inventory=g.scrap
	g.cheats[0]=true
	for id in [4,5,6,3,2,1,0]:
		var pt=post.home(id)
		place(pt)
		g.yaw=post.houses[id].angle+PI
		g.pitch=-.151
		await frames(17)
		ok(post.nearest==id and g.player.is_on_floor() and not w.in_water,"mailbox approach "+str(id))
		key(KEY_E)
		await frames(17)
		ok(post.busy==id and absf(post.houses[id].door.rotation.x)>.95,"swing mailbox "+str(id))
		await frames(29)
		ok(g.page=="atlas" and post.chart_open and post.current==id and post.visited(id),"read letter "+str(id))
		key(KEY_M)
		await frames(10)
	ok(post.guide==-1 and post.read_mask==127 and g.scrap>=inventory+75,"seven letters, one cabin")
	var resources=g.scrap
	var score=g.xp
	key(KEY_E)
	await frames(42)
	ok(g.page=="atlas" and post.read_mask==127 and g.scrap==resources and g.xp==score,"no duplicate post reward")
	g.action("wild_chart_pt_2")
	g.action("wild_chart_back")
	await frames(21)
	ok(g.page=="" and g.player.is_on_floor() and post.nearest==2,"return to waterfall post")
	g.save()
	g.reset_game("range_load")
	await frames(24)
	ok(post.nearest==2 and post.seen()==7 and not post.houses[4].mail.visible and not post.chart_open,"route persists")

func hike(path,reverse):
	var stops=PackedVector2Array()
	for i in range(14,526):
		stops.append(Vector2(path[i*2],path[i*2+1]))
	if reverse:stops.reverse()
	var start=stops[0]
	var begin=Vector3(start.x,w.height(start.x,start.y)+.18,start.y)
	place(begin)
	w.trees.step(begin,false)
	await frames(4)
	var missed=[]
	var ticks=0
	var wet=0
	var dist=0.
	for j in range(1,stops.size()):
		var target=stops[j]
		var before=w.xy(g.player.position)
		var last=before
		var frame=0
		while w.xy(g.player.position).distance_to(target)>.64:
			var dir=target-w.xy(g.player.position)
			g.yaw=atan2(-dir.x,-dir.y)
			g.simulate_buttons=[KEY_W]
			g.move_player(1./60.)
			ticks+=1
			frame+=1
			if r.depth>.08:wet+=1
			if ticks%12==0:w.trees.step(g.player.position,false)
			if ticks%24==0:await g.get_tree().physics_frame
			if frame%38==0:
				if last.distance_to(w.xy(g.player.position))<.17 or frame>240:
					missed.append([j,g.player.position])
					place(Vector3(target.x,w.height(target.x,target.y)+.27,target.y))
					break
				last=w.xy(g.player.position)
		dist+=before.distance_to(w.xy(g.player.position))
	g.simulate_buttons=[]
	print("ROUTE ",reverse," ",roundi(dist),"m ",ticks," ticks, underwater ",wet,", failures ",missed.size()," ",missed.slice(0,8))
	ok(missed.is_empty() and wet==0 and dist>1010.,"hiking "+("upstream" if reverse else "downstream"))
