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
	# Test both injury during a cast and an uninterrupted catch. Random
	# wildlife can otherwise interrupt the second cast at any time.
	var previous_shield=g.cheats[0]
	g.cheats[0]=true
	await frames(28)
	ok(w.fish.near()==23,"stream fishing "+str(g.player.position))
	key(KEY_Y)
	var tally=w.fish.creel
	ok(w.fish.active,"start cast before interruption")
	g.hurt=.64
	await frames(3)
	ok(not w.fish.active and w.fish.creel==tally and g.arms.visible,"injury cancels cast without a catch")
	await frames(41)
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
	if w.fish.stage!=5:print("Unexpected cast end ",g.feedback," progress ",w.fish.progress)
	ok(w.fish.stage==5 and w.fish.creel==before+1 and w.fish.records.has("虹鳟") and w.fish.art.model[2].visible,"reel and land river trout")
	ok(w.fish.spool>0 and w.fish.lever>0 and w.fish.spool>w.fish.lever,"reel gearing")
	key(KEY_Y)
	ok(not w.fish.active,"retrieve rod")
	g.cheats[0]=previous_shield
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
	await crossing()
	await waterworks()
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

func follow(route):
	var start=g.player.position
	for target in route:
		var time=0
		var before=g.player.position
		while time<196 and w.xy(g.player.position).distance_to(target)>.225:
			var direction=target-w.xy(g.player.position)
			g.yaw=atan2(-direction.x,-direction.y)
			g.simulate_buttons=[KEY_W]
			await g.get_tree().physics_frame
			time+=1
			if time%42==0:
				if before.distance_to(g.player.position)<.16:break
				before=g.player.position
		g.simulate_buttons=[]
		if w.xy(g.player.position).distance_to(target)>.33:
			print("BLOCK ",start," at ",g.player.position," for ",target)
			return false
	await frames(13)
	return g.player.is_on_floor()

func crossing():
	var ferry=w.ferry
	var bank=Vector3(ferry.X,w.height(ferry.X,401.36)+.2,401.36)
	w.travel(23)
	g.cheats[0]=true
	place(bank)
	await frames(21)
	var first=await follow([Vector2(ferry.X,397.5),Vector2(ferry.X,393.),w.xy(ferry.SOUTH)])
	ok(first and ferry.aboard(g.player.position),"walk from the postbox onto the service punt")
	if not first:return
	g.simulate_buttons=[]
	key(KEY_G)
	ok(not w.wayhouse.previewing,"no building on the punt")
	key(KEY_E)
	await frames(171)
	var delta=g.player.position-ferry.deck.position
	ok(ferry.phase>.24 and ferry.phase<.48 and ferry.aboard(g.player.position) and g.player.is_on_floor(),"upstream cable carries the standing player")
	g.save()
	g.reset_game("range_load")
	await frames(24)
	ok(ferry.target==1 and ferry.phase>.26 and ferry.phase<.51 and (g.player.position-ferry.deck.position).distance_to(delta)<.1,"resume a crossing without losing footing")
	await frames(367)
	ok(ferry.phase==1. and ferry.aboard(g.player.position) and not w.in_water,"north bank arrival")
	ok(await follow([Vector2(ferry.X,367.),Vector2(ferry.X,364.31),Vector2(-1087.15,362.66)]),"disembark at the cave")
	place(Vector3(ferry.X,37.51,393.1))
	await frames(21)
	key(KEY_E)
	await frames(43)
	ok(ferry.target==0 and ferry.phase<1. and not ferry.aboard(g.player.position),"call the boat from the far bank")
	await frames(504)
	place(ferry.SOUTH+Vector3(-2.06,-1.48,.0))
	await frames(12)
	ok(w.in_water and ferry.focus()=="board","can reach ladder from deep water")
	key(KEY_E)
	await frames(14)
	ok(ferry.aboard(g.player.position) and g.player.is_on_floor() and not w.in_water,"climb onto the deck")

func waterworks():
	var cave=w.hollow
	var entrance=Vector3(-1087.67,0.,365.18)
	entrance.y=w.height(entrance.x,entrance.z)+.26
	w.travel(23)
	g.cheats[0]=true
	place(entrance)
	await frames(26)
	var first=cave.LINE.slice(0,6)
	var last=cave.LINE.slice(6,11)
	var success=await follow(first)
	ok(success and cave.inside_now and cave.known and cave.close_to=="valve","walk from pool to turbine")
	if not success:return
	g.yaw=1.57
	key(KEY_E)
	await frames(55,[KEY_E])
	ok(cave.pressure>.27 and cave.pressure<.5 and not cave.powered,"partially open valve")
	await frames(57)
	ok(not cave.pressed and cave.pressure==0.,"released valve backs off")
	key(KEY_E)
	await frames(162,[KEY_E])
	ok(cave.powered and cave.running>0.,"generator starts")
	await frames(58)
	var count=0
	for bulb in cave.bulbs:
		if bulb.visible:count+=1
	ok(count==cave.bulbs.size() and count>4,"all gallery lamps on")
	success=await follow(last)
	ok(success and cave.inside_now and cave.close_to=="desk","through the limestone bend to the radio")
	if not success:return
	g.yaw=.0
	g.pitch=-.19
	key(KEY_E)
	ok(g.page=="dial","radio controls")
	key(KEY_E)
	ok(not cave.reported and g.page=="dial","static away from carrier")
	var scrap=g.scrap
	for i in 3:key(KEY_UP)
	for i in 2:key(KEY_RIGHT)
	key(KEY_E)
	ok(cave.reported and cave.dial==936 and g.scrap==scrap+42,"tune to 93.6 and acknowledge")
	key(KEY_E)
	key(KEY_E)
	key(KEY_E)
	ok(g.page=="" and g.scrap==scrap+42,"no duplicate bonus")
	var saved=g.player.position
	g.save()
	g.reset_game("range_load")
	await frames(26)
	ok(cave.powered and cave.reported and cave.inside_now and g.player.position.distance_to(saved)<.2 and g.player.is_on_floor(),"load below ground with power")
	var hit=g.ray(g.cam.global_position,Vector3.UP,14.)
	ok(hit and hit.collider==cave.body and hit.position.y>saved.y+2.,"solid roof over sleeping receiver")
	last.reverse()
	first.reverse()
	ok(await follow(last+first) and not cave.inside_now,"walk back to daylight")
	ok(not cave.inside(Vector3(-1087.,w.height(-1087.,333.)+2.,333.)),"above tunnel is outdoors")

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
