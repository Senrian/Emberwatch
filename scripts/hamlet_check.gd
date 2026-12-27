extends "res://scripts/cedar_check.gd"
var kinds={}
var finishers={}

func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	w.travel(2)
	await frames(4)
	g.set_physics_process(false)
	h=w.hamlets
	ok(h.sites.size()==60,"all stops registered")
	ok(h.art.houses.homes.size()>75,"street houses with independent fittings")
	for id in h.sites:
		await check_stop(id)
	ok(kinds.size()==5 and finishers.size()==5,"five distinct hand tasks")
	ok(h.count==finishers.size(),"each task paid once")
	var saved=g.read_snapshot(g.actual_save)
	ok(saved.frontier.modules.get("hamlets",{}).get("count",-1)==h.count,"workshop log in on-disk save")
	h.restore({})
	ok(h.count==0 and h.served.size()==0 and h.active==-1 and not h.busy,"legacy save starts clean")
	h.restore(saved.frontier.modules.get("hamlets",{}))
	ok(h.served.size()==finishers.size(),"stamps recovered")
	await check_leisure()
	print("VILLAGE_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)

func check_stop(id):
	if id in range(51,58):
		w.mail.read_mask=127
		w.mail.current=id-51
		w.travel(-3)
	else:w.travel(id)
	await frames(2)
	h.step(.03)
	var s=h.sites[id]
	var tag="%d %s "%[id,s.info[0]]
	ok(h.active==id and is_instance_valid(h.worker),tag+"arrival, maker")
	if h.active!=id:return
	key(KEY_9)
	ok(h.guide==id,tag+"local guide")
	if id in range(35,51):ok(w.relay.safe(g.player.position),tag+"protected arrival")
	var top=s.frame*Vector3(0,2.31,1.66)
	var ray=g.ray(top,Vector3.DOWN,5.)
	ok(ray and absf(ray.position.y-s.frame.origin.y)<1.28,tag+"walkable landing")
	if not ray:return
	g.player.position=ray.position+Vector3.UP*.07
	g.player.velocity=Vector3.ZERO
	g.yaw=s.frame.basis.get_euler().y
	g.pitch=-.44
	g.update_cam()
	h.step(.03)
	var old=h.count
	key(KEY_E)
	ok(h.busy,tag+"E starts "+s.info[2])
	if not h.busy:
		print("DESK ",id," active ",h.active," avail ",h.available()," loc ",s.frame.affine_inverse()*g.player.position," battle ",w.in_battle()," page ",g.page," reload ",g.reload_time," arms ",g.shot_time)
		return
	var type=h.method
	kinds[type]=id
	h.step(.03)
	key(KEY_ESCAPE)
	ok(not h.busy and h.count==old and g.page=="" and g.arms.visible,tag+"withdraw")
	if finishers.has(type):return
	key(KEY_E)
	h.step(.03)
	if type==h.Method.WEAVE:
		key(KEY_RIGHT)
		ok(h.pieces==0 and h.misses==1,"cannot weave backwards")
		h.step(.2)
	for f in 380:
		if not h.busy:break
		g.simulate_buttons=[]
		match type:
			h.Method.WEAVE:key(KEY_LEFT if h.pieces%2==0 else KEY_RIGHT)
			h.Method.SORT:key(KEY_UP if h.selection==0 else KEY_DOWN)
			h.Method.STRIKE:
				if absf(h.meter-.632)<.05:key(KEY_E)
			h.Method.PRESS:g.simulate_buttons=[KEY_E]
			h.Method.WIND:
				if h.meter<.592:g.simulate_buttons=[KEY_E]
		h.step(1./60.)
	g.simulate_buttons=[]
	ok(h.count==old+1 and h.done() and not h.busy,tag+"finish")
	if not h.done():return
	finishers[type]=id
	key(KEY_E)
	ok(not h.busy and h.count==old+1,tag+"no second payout")

func localize(id,p):
	w.travel(id)
	await frames(2)
	place(p)
	h.step(.01667)

func check_leisure():
	var a=h.leisure
	await localize(41,a.SEAT+Vector3(.2,.075,.74))
	key(KEY_E)
	ok(a.mode==a.Scene.SWING,"E sits on swing")
	var excursion=.0
	for j in 420:
		g.simulate_buttons=[KEY_W if a.omega>0 else KEY_S]
		h.step(1./60.)
		excursion=maxf(excursion,absf(a.angle))
	g.simulate_buttons=[]
	ok(excursion>.49 and excursion<.95,"pendulum gains speed with alternating drive")
	var energy=pow(a.omega,2)*.5+9.81/a.LINE*(1.-cos(a.angle))
	for j in 320:h.step(1./60.)
	ok(pow(a.omega,2)*.5+9.81/a.LINE*(1.-cos(a.angle))<energy*.55,"pendulum decays on its own")
	key(KEY_T)
	ok(w.photo.active,"can frame a photo from the seat")
	w.photo.stop()
	key(KEY_SPACE)
	ok(not a.active() and g.arms.visible and absf(g.cam.position.y-1.65)<.01,"safe seat exit")
	await localize(44,a.EDGE+Vector3.UP*.04)
	g.health=g.maxhp()-49.
	w.cold=61.
	g.stamina=48.
	key(KEY_E)
	ok(a.mode==a.Scene.SOAK,"step into spring")
	for j in 591:h.step(1./60.)
	ok(g.health==g.maxhp()-22. and w.cold==0. and g.stamina==100. and g.cam.global_position.distance_to(a.BATH)<.09,"one treatment and seated head height")
	key(KEY_E)
	key(KEY_E)
	for j in 620:h.step(1./60.)
	ok(g.health==g.maxhp()-22.,"no duplicate treatment")
	w.travel(49)
	await frames(2)
	ok(not a.active() and g.arms.visible,"travel releases bath camera")
	var pearl=a.bay.pearl_point
	ok(a.bay.pearl_baskets.size()==2 and pearl.x< -1400,"clam bed and baskets built")
	var start=g.scrap
	for turn in 2:
		place(pearl+Vector3(0,.15,-.92))
		h.step(.03)
		key(KEY_E)
		ok(a.mode==a.Scene.CLAM,"clam ready "+str(turn))
		for j in 42:h.step(1./60.)
		g.simulate_buttons=[KEY_E]
		for j in 70:h.step(1./60.)
		g.simulate_buttons=[]
		h.step(.03)
		ok(a.carrying and not a.active(),"timed release")
		var data=g.read_snapshot(g.actual_save).frontier.modules.hamlets
		h.restore(data)
		ok(a.carrying,"in-hand pearl survives saving")
		place(a.bay.pearl_baskets[turn]+Vector3.UP*.21)
		h.step(.03)
		key(KEY_E)
		ok(not a.carrying and (a.gems&(1<<turn))!=0,"basket packed")
	ok(g.scrap==start+42 and a.pearls==2 and a.gems==3,"paired delivery once")
	w.night_count+=1
	h.step(.03)
	ok(a.gems==0 and a.pearls==2,"next tide")
	w.travel(41)
	await frames(2)
	h.step(.03)
	key(KEY_M)
	w.viewed=41
	key(KEY_9)
	ok(g.page=="atlas" and h.book.active and h.book.selected()==41,"M then 9 opens local directory")
	var choices=[]
	for area in h.book.PAGES.size():
		h.book.choose("wild_book_area_"+str(area))
		for j in h.book.region().size():
			choices.append(h.book.selected())
			key(KEY_DOWN)
		key(KEY_RIGHT)
		h.book.choose("wild_book_area_"+str(area))
		h.book.choose("wild_book_row_0")
		ok(h.book.selected()==h.book.PAGES[area][1][0],"directory chapter "+str(area))
	ok(choices.size()==60 and choices.all(func(id):return h.sites.has(id)),"directory coverage")
	h.book.choose("wild_book_area_1")
	h.book.choose("wild_book_row_1")
	key(KEY_ENTER)
	await frames(2)
	h.step(.03)
	ok(g.page=="" and h.active==44 and h.guide==44 and not h.book.active,"directory jump and guidance")
	var collisions=[]
	for id in w.NAMES.size():
		var c=w.land.SITES[id]*(717./8192.)+w.LABELS[id]
		var dims=Vector2(w.NAMES[id].length()*15+12,22)
		var rect=Rect2(c-dims*.5,dims)
		for j in w.NAMES.size():
			var p=w.land.SITES[j]*(717./8192.)
			if rect.has_point(p):collisions.append([id,j])
			if j>=id:continue
			var sz=Vector2(w.NAMES[j].length()*15+12,22)
			if rect.intersects(Rect2(p+w.LABELS[j]-sz*.5,sz)):collisions.append([id,j])
	ok(collisions.is_empty(),"all atlas labels separated "+str(collisions))
