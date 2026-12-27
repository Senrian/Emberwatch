extends "res://scripts/cedar_check.gd"
const Sites=preload("res://scripts/east29_sites.gd")
const Bounds=preload("res://scripts/range_limits.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
var e

func run(game):
	g=game
	w=g.frontier
	g.reset_game("range")
	w.travel(Sites.FIRST)
	await frames(5)
	e=w.east
	ok(w.enabled and e.here() and e.nearest==201 and e.visited.has(201),"Jingui arrival")
	ok(e.props.conflicts.is_empty(),"No parcel overlap")
	ok(e.props.lots.size()>650 and e.props.stores.size()>=145,"full city")
	ok(e.city.utilities.count>5000 and e.city.utilities.slots==2,"pavement assets and parking")
	ok(w.land.east.spans.size()==9,"nine bridge corridors")
	ok(w.hamlets.supper!=null,"kitchen module")
	ok(Bounds.contains(Vector3(4100,2,900)) and Bounds.contains(Vector3(2144,15,4344)),"both sheets connected")
	ok(Bounds.contains(Vector3(4211,0,-1040)) and Bounds.contains(Vector3(12887,0,-3900)),"open alpine border")
	ok(Bounds.contains(Vector3(14,0,4301)) and Bounds.contains(Vector3(-2880,0,6538)),"southwest open sea and island")
	ok(Bounds.contains(Vector3(14350,0,0)) and Bounds.contains(Vector3(19488,173,-1824)),"Sunroad is east of old coast")
	for p in [Vector3(4211,0,-4070),Vector3(-4057,0,4301),Vector3(20450,0,0),Vector3(6068,0,7223),Vector3(-4211,0,0)]:
		ok(not Bounds.contains(p) and Bounds.contains(Bounds.clamp_position(p,3.),3.),"outside world edge "+str(p))
	ok(e.fields.visits<e.fields.stream.accepted/2 and e.fields.stream.accepted>60,"distant farms sleep on arrival")
	ok(e.props.art.occupied.size()<e.props.lots.size(),"local facades only")
	ok(w.land.east.floor_pages.size()<=25 and not w.land.east.floor_pages.is_empty(),"local height pages")
	score_checks()
	await map_survey()
	await airport_wayfinding()
	await voyage()
	await transport()
	await economy()
	await civilian()
	await courts_and_piers()
	await night_watch()
	await gatehouses()
	await pine_escort()
	await ship_radio()
	await ceramic_practice()
	await watch_stars()
	await rural_visits()
	await weigh_market()
	await signal_watch()
	await scenic_routes()
	await story_book()
	await pedaling()
	await sidewalk()
	key(KEY_M)
	await frames(2)
	ok(g.page=="atlas" and e.atlas.active,"local atlas by default")
	key(KEY_E)
	ok(not e.atlas.active,"northern atlas")
	key(KEY_E)
	key(KEY_3)
	ok(e.atlas.active and e.atlas.section==2,"southern navigation")
	key(KEY_DOWN)
	key(KEY_SPACE)
	ok(e.atlas.destination==218,"set southern pin")
	key(KEY_ENTER)
	await frames(3)
	ok(e.nearest==218 and g.page=="" and e.atlas.destination==-1,"travel to arcade")
	key(KEY_0)
	await frames(2)
	ok(g.page=="supper","portable kitchen")
	key(KEY_0)
	ok(g.page=="","close kitchen")
	for i in Sites.TOWNS.size():
		var id=Sites.FIRST+i
		w.travel(id)
		await frames(5)
		var q=g.player.position
		var top=q+Vector3.UP*1.68
		var ray=g.ray(top,Vector3.DOWN,4.)
		ok(e.nearest==id and w.relay.safe(q) and w.xy(q).distance_to(Sites.pos(id))<1.2,"protected "+str(id)+" "+Sites.name_of(id))
		ok(ray and absf(ray.position.y-q.y)<.8 and q.y> -6.,"solid landing "+str(id)+" "+str(q))
	ok(e.visited.size()==Sites.TOWNS.size(),"visited every district")
	ok(e.props.art.removed>0 and e.props.art.occupied.size()<180,"remote facades retired")
	ok(w.land.east.released>5 and w.land.east.floor_pages.size()<=30,"distant terrain retired")
	print("STREAM DIAGNOSTICS  ",e.fields.stream.accepted," farms ",e.fields.instances," objects ",e.fields.stream.peak_usec," us peak per batch / ",w.land.east.resident_peak," physics pages / ",e.props.art.removed," facades released")
	print("STREAM CACHE ",e.fields.records.hits," baked plots, ",e.fields.records.misses," remapped, slowest ",e.fields.records.peak_label," ",e.fields.records.peak_usec," us, ",e.props.art.facades.deferred+e.props.art.interiors.deferred," disk waits deferred")
	var saved=e.state()
	e.restore({})
	ok(e.visited.size()<=1 and e.atlas.destination==-1,"migrate pre-east slot")
	e.restore(saved)
	ok(e.visited.size()==Sites.TOWNS.size(),"new atlas restored")
	var bed=e.props.homes[0]
	place(bed.tr*bed.spec.stove_spot)
	await frames(3)
	ok(e.inside(g.player.position) and not w.hamlets.supper.kitchen().is_empty(),"home kitchen in reach")
	g.set_physics_process(false)
	await bridges()
	w.travel(201)
	g.set_physics_process(true)
	await frames(2)
	ok(g.save(),"east save")
	g.reset_game("range_load")
	await frames(4)
	ok(e.nearest==201 and e.visited.size()==Sites.TOWNS.size(),"east resume")
	w.travel(41)
	await frames(4)
	ok(not e.here() and not e.traffic.active and w.hamlets.active==41,"northern return")
	print("ESTUARY_TESTS_COMPLETE ",total," failures ",failures)
	g.get_tree().quit(1 if failures else 0)

func transport():
	var t=e.traffic
	place(Vector3(6748,2.69,1140.65))
	await frames(2)
	ok(t.nearby()==t.cars[0],"car parking access")
	key(KEY_E)
	await frames(2)
	ok(t.active and t.driving and w.transit(),"enter private car")
	if t.active:
		var before=t.cabin
		key(KEY_V)
		ok(t.cabin!=before,"switch car camera")
		var data=t.state()
		t.stop()
		t.restore(data)
		ok(t.active and t.driving,"load at the wheel")
		key(KEY_E)
		await frames(2)
		ok(not t.active and not w.transit(),"step out of car")
		t.stop()
	for j in [0,3,7,11]:
		var q=Stops.POINTS[j]-Stops.direction(j)*1.24
		place(Vector3(q.x,2.66,q.y))
		await frames(2)
		ok(t.platform()==j,"platform "+str(j))
		key(KEY_E)
		await frames(2)
		ok(t.active and not t.driving and w.transit(),"boarding "+str(j))
		if not t.active:continue
		key(KEY_SPACE)
		key(KEY_SPACE)
		ok(t.seat==2,"front door camera")
		key(KEY_R)
		await frames(3)
		ok(not t.active and w.xy(g.player.position).distance_to(Stops.POINTS[Stops.next(j)])<12.,"disembark "+str(j))
		t.stop()

func bridges():
	var ground=w.land.east
	var bike=w.bike
	for i in ground.bridges.size():
		var span=ground.spans[i]
		var dir=Vector3(span[2].x,0.,span[2].y)
		var worst=.0
		var grade=.0
		var end=Vector3.ZERO
		for j in 31:
			var t=j/30.
			var p=span[0].lerp(span[1],t)
			var v=Vector3(p.x,ground.arch(i,t),p.y)
			var hit=g.ray(v+Vector3.UP*1.8,Vector3.DOWN,4.)
			worst=maxf(worst,absf(hit.position.y-v.y) if hit else 100.)
			if j>0:grade=maxf(grade,absf(v.y-end.y)*30./span[3])
			worst=maxf(worst,absf(bike.surface(v)-v.y))
			end=v
		ok(worst<.172 and grade<.16,"deck collision "+str(i)+" deviation "+str(worst)+" grade "+str(grade))
		bike.pos=Vector3(span[0].x,ground.arch(i,.0),span[0].y)-dir*1.11
		bike.speed=24.
		bike.vertical=.0
		var passed=true
		for j in ceili((span[3]+3.6)/.4):
			if not bike._move(1./60.,dir):
				passed=false
				break
		ok(passed,"ride bridge "+str(i)+" at "+str(bike.pos))
	bike.stop()

func face(p,look):
	place(p)
	var dir=(look-g.cam.global_position).normalized()
	g.yaw=atan2(-dir.x,-dir.z)
	g.pitch=asin(dir.y)
	g.update_cam()

func economy():
	var a=e.activities
	var trade=a.trade
	var pantry=a.pantry
	var f=e.fields
	var store=a.town_stores[201][0]
	var cabinet=e.props.homes[0]
	w.travel(201)
	await frames(51)
	ok(e.life.actors.size()>=2 and e.life.actors.size()<=e.life.density,"street actors active and capped")
	ok(a.market.size()>230,"interactive counters")
	var previous=f.visits
	for id in range(207,224):f.load_near(Sites.arrival(w,id),460.)
	ok(f.visits>previous and a.bind_count>2000,"bind crops on first visit")
	var links_before=a.bind_count
	f.load_near(Sites.arrival(w,209),460.)
	ok(links_before==a.bind_count,"no duplicate planting on return")
	for j in Sites.TOWNS.size():
		var id=j+Sites.FIRST
		ok(a.town_stores.has(id) and not a.town_stores[id].is_empty(),"local shop "+str(id))
	face(cabinet.tr*Vector3(1.59,.11,.57),cabinet.tr*a.SWITCH)
	await frames(3)
	ok(a.bulbs[0].visible and a.focus.get("type","")=="lamp","lamp switch in reach")
	key(KEY_E)
	await frames(1)
	ok(not a.bulbs[0].visible,"lamp goes dark")
	key(KEY_E)
	ok(a.bulbs[0].visible,"lamp goes on")
	for part in a.USE:
		face(cabinet.tr*cabinet.spec[part+"_spot"],cabinet.tr*cabinet.spec[part])
		await frames(2)
		ok(a.focus.get("type","")==part,"usable from home "+part)
		if part=="stove":
			key(KEY_E)
			ok(g.page=="supper" and pantry.oven!="","kitchen interaction starts cooking")
			key(KEY_ESCAPE)
		if part=="table":
			key(KEY_E)
			ok(g.page=="eastshop" and trade.place.get("kind","")=="table","home table menu")
			key(KEY_ESCAPE)
	g.menu("")
	for post in a.market.values():
		if post.town!=202 or post.kind!="stall":continue
		face(post.visitor,post.pos)
		await frames(2)
		ok(a.focus.get("id",-1)==post.id,"market counter "+str(post.booth))
		if post.booth==1:
			var fish=pantry.amount("fish")
			var cash=g.scrap
			key(KEY_E)
			ok(g.page=="eastshop" and trade.rows[0]=="fish","face and enter fishmonger")
			key(KEY_E)
			var paid=trade.price("fish")
			ok(g.scrap==cash-paid and pantry.amount("fish")==fish+1 and trade.left("fish")==7,"purchase debits, produces food and decreases shelf stock")
			key(KEY_RIGHT)
			if trade.rows.has("fish"):
				trade.cursor=trade.rows.find("fish")
				key(KEY_E)
				ok(g.scrap==cash-paid+trade.offer("fish") and pantry.amount("fish")==fish,"sell to stall without creating items")
			else:ok(false,"cannot locate carried fish")
			key(KEY_ESCAPE)
	face(store.visitor,store.npc+Vector3.UP*1.36)
	await frames(2)
	key(KEY_E)
	ok(g.page=="eastshop","store visit from eye height")
	if g.page=="eastshop":
		trade.choose(2)
		key(KEY_E)
		ok(trade.order==201 and e.atlas.destination==206,"accept community request")
		key(KEY_ESCAPE)
		var snapshot=e.state()
		e.restore({})
		e.restore(snapshot)
		ok(trade.order==201 and e.atlas.destination==206,"order travels with save")
		var other=a.town_stores[206][0]
		face(other.visitor,other.pos)
		await frames(2)
		key(KEY_E)
		if g.page=="eastshop":
			var qty=pantry.amount("rice")
			if qty>0:pantry.take("rice",qty)
			key(KEY_E)
			ok(trade.order==201 and trade.earnings==0,"request cannot consume missing goods")
			pantry.add("rice",2)
			var paid=trade.reward(201)
			var balance=g.scrap
			key(KEY_E)
			ok(pantry.amount("rice")==0 and trade.order==-1 and trade.earnings==1 and g.scrap==balance+paid,"community request paid once")
			key(KEY_ESCAPE)
		else:ok(false,"face delivery counter")
	var tested={}
	for plan in f.plots:
		if not plan.has("targets"):continue
		for slot in plan.targets:
			var product=plan.produce[slot]
			if not a.REAP.has(product) or tested.has(product):continue
			var v=plan.points[slot]
			var info=a.REAP[product]
			var from=v+Vector3.BACK*1.65
			from.y=w.height(from.x,from.z)+.1
			face(from,v+Vector3.UP*info[4])
			var item=a.select()
			if item.get("type","")!="crop" or item.pair!=Vector2i(plan.id,slot):continue
			var count=trade.quantity(info[2])
			ok(a.interact() and not a.work.is_empty(),"start gathering "+product)
			if a.work.is_empty():continue
			a.elapsed=1.
			a.step(.01)
			ok(trade.quantity(info[2])==count+1 and f.harvested(plan,slot),"gather "+product)
			var state=a.state()
			a.restore({})
			ok(not f.harvested(plan,slot),"new slot resets "+product)
			a.restore(state)
			ok(f.harvested(plan,slot),"reload picked "+product)
			tested[product]=true
			break
	ok(tested.size()>=8,"local harvest "+str(tested.keys()))
	w.advance(24.)
	a.step(.03)
	ok(a.harvested.is_empty() and trade.spent.is_empty(),"next day regrowth and resupply")
	var b=e.city.benches[0][0]
	face(b*Vector3(.0,.12,1.24),b*Vector3(.0,.57,.0))
	await frames(2)
	key(KEY_E)
	ok(not a.sit.is_empty(),"rest on park bench")
	var hour=w.hour
	key(KEY_R)
	ok(absf(fposmod(w.hour-hour,24.)-1.)<.01,"advance one hour on bench")
	key(KEY_E)
	ok(a.sit.is_empty(),"leave bench")
	w.travel(201)
	await frames(4)

func civilian():
	w.travel(201)
	await frames(5)
	var a=e.activities
	var city=a.civic
	var h=e.props.homes[0]
	var d=city.home_index[a.business_id(h)]
	face(h.tr*Vector3(.0,.16,3.225),h.tr*Vector3(.0,1.32,1.77))
	await frames(2)
	ok(a.focus.get("job","")=="door","front door outside")
	key(KEY_E)
	await frames(51)
	var q=h.tr*Vector3(.0,1.,3.2)
	ok(not d.open and d.value==.0 and g.ray(q,-h.front,2.68),"closed door stops movement")
	var snapshot=a.state()
	a.restore({})
	a.restore(snapshot)
	ok(not d.open and d.value==.0,"door retained on restore")
	key(KEY_E)
	await frames(49)
	ok(d.open and d.value==1. and not g.ray(q,-h.front,2.68),"door opens and clears path")
	for data in city.landings:
		var source=data[0]
		var lamp=data in e.county.shoreline.panels
		var forward=Vector3.LEFT if lamp else Vector3.BACK
		var start=source+forward*1.492-Vector3.UP*1.23
		if lamp:
			start=Vector3(source.x-1.52,source.y-1.56,source.z)
			if source.y>40.:start=Vector3(source.x-1.26,e.county.shoreline.balcony.y+.063,source.z)
		face(start,source)
		await frames(42)
		city.transport=.0
		key(KEY_E)
		await frames(8)
		ok(g.player.position.distance_to(data[1])<.94,"lift "+data[3]+" source "+str(start)+" arrived "+str(g.player.position))
		ok(g.player.is_on_floor(),"stable floor "+data[3])
	var hall=city.hub
	for i in 6:
		var target=hall.spec.frames[i]
		face(hall.tr*Vector3(target.x,.12,-11.697),hall.tr*target)
		await frames(3)
		ok(a.focus.get("job","")=="gallery" and a.focus.info==i,"gallery slot "+str(i))
		if i==2:
			key(KEY_E)
			ok(w.photo.active and g.page=="album" and w.photo.guest==-4,"gallery uses local album")
			w.photo.stop()
			g.menu("")
	face(hall.tr*Vector3(13.84,.11,-2.46),hall.tr*hall.spec.piano)
	await frames(3)
	key(KEY_E)
	ok(g.page=="upright","play piano")
	if g.page=="upright":
		var instr=city.piano
		key(KEY_R)
		for i in [KEY_A,KEY_G,KEY_K]:
			key(i)
			instr.step(.4)
		key(KEY_R)
		ok(instr.track.size()==3 and absf(instr.track[-1][0]-.8)<.25,"keyboard timing")
		key(KEY_P)
		instr.step(1.02)
		ok(instr.playing and instr.play_index==3,"play recorded phrase")
		key(KEY_L)
		for id in instr.STUDY:key(instr.KEYS[id])
		ok(instr.learned,"complete music lesson")
		key(KEY_ESCAPE)
		ok(g.page=="" and not instr.playing,"leave piano")
		var score=instr.state()
		instr.restore({})
		instr.restore(score)
		ok(instr.track.size()==3 and instr.learned,"song and progress restored")
	for i in city.closeup.size():ok(not city.closeup[i].is_empty(),"photo viewpoint "+str(i))
	var qport=e.county.shoreline
	for port in qport.paths:
		var path=qport.paths[port]
		var largest=.0
		var drift=.0
		for n in range(1,path.size()):
			var v=path[n]-path[n-1]
			largest=maxf(largest,absf(v.y/v.z))
			for j in 4:
				var p=path[n-1].lerp(path[n],.14+j*.215)
				var above=p+Vector3.UP*.66
				var hit=g.ray(above,Vector3.DOWN,1.62)
				if hit:drift=maxf(drift,absf(hit.position.y-p.y))
				else:drift=100.
		ok(largest<.61 and drift<.42,"jetty "+str(port)+" slope "+str(largest)+" ray drift "+str(drift))
	w.travel(201)
	await frames(2)

func courts_and_piers():
	var s=e.activities.civic.sports
	var hall=e.activities.civic.hall
	face(hall.tr*Vector3(5.,.11,1.55),hall.tr*hall.spec.rims[1])
	await frames(3)
	var bullets=g.mag.duplicate()
	key(KEY_E)
	await frames(2)
	ok(s.active and s.current==hall,"arena in play")
	if s.active:
		for j in [0,1]:
			for gap in [2.,5.,6.74,7.,10.33,14.,19.]:
				var rim=hall.spec.rims[j]
				var at=Vector3(rim.x-signf(rim.x)*gap,.119,1.)
				face(hall.tr*at,hall.tr*rim)
				s.catch_ball()
				s.survey()
				s.hand_time=.69
				s.pose(.01)
				s.charge=s.power
				var before=s.points
				s.release()
				for count in 680:
					s.advance(1./240.)
					if s.points!=before:break
				ok(s.points-before==(3 if Vector2(at.x-rim.x,at.z).length()>=6.75 else 2),"jump shot score "+str([j,gap]))
				var single=s.points
				for count in 123:s.advance(1./240.)
				ok(s.points==single,"no double scoring")
		s.pos=Vector3(12.4,3.68,.0)
		s.velocity=Vector3(5.,.0,.0)
		s.held=false
		for i in 15:s.advance(1./240.)
		ok(s.velocity.x<.0 and s.clipped,"backboard reflection")
		s.pos=Vector3(12.2,3.39,.0)
		s.velocity=Vector3(.0,-5.,.0)
		for i in 10:s.advance(1./240.)
		ok(s.velocity.y>.0,"rim reflection")
		s.catch_ball()
		key(KEY_G)
		ok(s.timed and s.time_left==60.,"timed round")
		s.time_left=.3
		s.points=12
		await frames(36)
		ok(s.complete and s.best==12,"timed challenge saved")
		key(KEY_E)
		ok(not s.active and g.mag==bullets,"leave sport without consuming ammo")
	for port in [210,219,221]:
		w.travel(port)
		place(w.boat.BERTHS[port]+Vector3(-5.,1.75,.0))
		await frames(3)
		ok(w.fish.near()==port and w.boat.nearby(),"jetty activities "+str(port))
		key(KEY_E)
		await frames(3)
		ok(w.boat.active and w.boat.motor() and w.boat.port==port,"board fishing launch "+str(port))
		if not w.boat.active:continue
		var old=w.boat.save_state()
		w.boat.load_state(old)
		await frames(2)
		ok(w.boat.active and w.boat.motor() and w.boat.port==port,"restore fishing launch "+str(port))
		key(KEY_E)
		await frames(3)
		ok(not w.boat.active and w.boat.nearby(),"step onto jetty "+str(port))
	w.travel(202)
	await frames(3)
	var a=e.activities
	var t=a.trade
	var qty=w.fish.creel
	w.fish.keep(7,1.27)
	for row in a.market.values():
		if row.kind=="stall" and row.booth==1:
			t.open(row)
			t.choose(1)
			var i=t.rows.find("creel/"+str(qty))
			ok(i>=0,"freshly caught fish present at fishmonger")
			if i>=0:
				var cash=g.scrap
				var price=w.fish.market_rows()[qty].price
				t.cursor=i
				t.confirm()
				ok(w.fish.creel==qty and g.scrap==cash+price,"fresh catch sold once for recorded weight")
			t.close()
			break
	w.travel(201)
	await frames(5)

func night_watch():
	var h=e.watch
	place(h.HOME+Vector3(0.,.16,19.))
	await frames(4)
	var cash=g.scrap
	var cheats=g.cheats.duplicate()
	var hour=w.hour
	g.cheats[2]=false
	g.scrap=400
	key(KEY_J)
	ok(g.page=="jingui","open watch duty")
	if g.page!="jingui":return
	key(KEY_2)
	key(KEY_3)
	key(KEY_4)
	ok(h.grade==1 and h.guns and h.equipment and h.reinforced==1 and g.scrap==236,"pay for gate and two sentries")
	key(KEY_4)
	var d=h.state()
	h.restore({})
	ok(not h.guns and not h.equipment and h.reinforced==0 and h.alert,"old save defaults without sentries")
	h.restore(d)
	key(KEY_4)
	ok(h.guns and h.equipment and g.scrap==236 and h.posts[0].node.visible,"arm restored equipment for free")
	key(KEY_4)
	key(KEY_ENTER)
	ok(h.active and w.in_battle() and not g.save_allowed(),"begin duty and protect save")
	if not h.active:return
	w.travel(215)
	ok(e.nearest==201 and h.active,"no teleport in combat")
	h.clock=.001
	await frames(4)
	ok(e.city.lockdown and h.in_play()==1,"admitted first attacker")
	if h.in_play()>0:
		var z=h.intruders[0]
		var pos=z.pos
		g.cheats[4]=true
		await frames(3)
		ok(z.pos==pos,"frozen attacker")
		g.cheats[4]=false
		h.spawn_cd=.0
		await frames(3)
		if h.intruders.size()>1:
			var v=h.intruders[1]
			v.pos=h.HOME+Vector3(v.dx,.0,31.)
			v.stage=1
			for i in 63:h.move(v,1./60.)
			if v.has("clutch"):
				var rig=v.clutch
				ok(rig.ready and rig.peak_error<.022 and rig.hands[0].distance_to(rig.markers[0])<.015,"rail has two hands "+str(rig.peak_error))
				ok(rig.aim(.87).y>rig.aim(.61).y and rig.aim(.61).y>rig.aim(.3).y,"hit test follows posed bones")
				g.swarm.hit(v,1.,true)
				for i in 38:h.move(v,1./60.)
				ok(v.stage==1 and not v.has("clutch") and absf(v.pos.y-h.HOME.y)<.03,"interrupt climb before mantle "+str([v.stage,v.lift,v.stun,v.pos,v.hp]))
			else:ok(false,"vault skeleton")
			for i in 240:h.move(v,1./60.)
			ok(v.stage>=3 and v.pos.z<h.HOME.z+29.,"climber landed inside")
		h.hp=9.
		z.target="gate"
		h.hit_object(z)
		ok(e.city.breached and h.hp==0.,"door breached")
		e.city.update_gate(2.,g.player.position)
		ok(e.city.gate_height==1.,"open path")
		z.target="power"
		h.hit_object(z)
		var damage=h.supply
		place(h.HOME+h.RELAY+Vector3(0,.16,1.4))
		key(KEY_E)
		ok(h.supply>damage and h.repair>0.,"field repair")
		h.supply=.0
		await frames(2)
		ok(not h.active and not e.city.lockdown and g.health==g.maxhp(),"rescue and reopen courtyard")
	w.hour=21.
	h.last=-3
	h.idle=68.
	await frames(5)
	ok(h.siren,"night warning precedes combat")
	h.clock=.001
	await frames(3)
	ok(h.delegated==1 and not h.active and not h.siren,"passive delegation")
	w.hour=hour
	h.grade=0
	h.start()
	for i in 64:
		if not h.active:break
		if h.clock>.0:h.clock=.001
		h.spawn_cd=.0
		await frames(2)
		for foe in h.intruders:
			if foe.hp>0.:g.swarm.hit(foe,9999.,true,true)
	ok(h.wins==1 and h.best==1 and h.listed==17 and not w.in_battle() and g.save_allowed(),"three waves end and checkpoint")
	h.start()
	key(KEY_J)
	key(KEY_1)
	ok(h.delegated==2 and not h.active and g.page=="","hand off live watch")
	for x in [-12.79,12.79]:
		place(h.HOME+Vector3(x,.04,20.5))
		g.yaw=PI
		await frames(73,[KEY_W])
		ok(g.player.position.y>h.HOME.y+1.54,"usable parapet "+str(g.player.position-h.HOME))
	g.scrap=cash
	g.cheats=cheats
	w.travel(201)
	await frames(5)

func scenic_routes():
	var book=e.walks
	ok(book.locations.size()==Sites.TOWNS.size(),"scenic points")
	key(KEY_M)
	key(KEY_1)
	key(KEY_P)
	ok(book.goal==201,"marker to scenic spot")
	key(KEY_V)
	await frames(7)
	ok(book.goal==-1 and g.page=="","V travel")
	for id in range(201,Sites.FIRST+Sites.TOWNS.size()):
		w.travel(id,true)
		await frames(18)
		var site=book.locations[id]
		var actual=g.player.position
		var eye=actual+Vector3.UP*1.6
		var shot=g.ray(eye,-g.cam.global_basis.z,1.13)
		ok(actual.distance_to(site.at)<.53 and g.player.is_on_floor() and w.relay.safe(actual) and not w.in_water,"scenic ground "+str(id)+" "+str(site.at)+" -> "+str(actual))
		ok(not shot,"scenic line of sight "+str(id))
		ok(book.closest==id and book.available(),"stamp in reach "+str(id))
	w.travel(209,true)
	await frames(6)
	key(KEY_E)
	ok(book.armed==209,"begin birdwatch")
	await frames(104)
	ok(book.stamped.has(209) and w.binoculars,"stamp plus binoculars")
	if w.binoculars:key(KEY_N)
	var pos=g.player.position
	ok(g.save(),"save lookout at height")
	g.reset_game("range_load")
	await frames(12)
	ok(g.player.position.distance_to(pos)<.5 and book.stamped.has(209),"reload above ground")
	w.travel(201)
	await frames(4)

func pedaling():
	var c=e.cycle
	var a=e.activities
	var shelves=0
	for id in e.lane.groups:
		ok(not e.lane.groups[id].is_empty(),"furnished district "+str(id))
	for item in c.gear.values():
		face(item.visitor,item.pos)
		var focus=a.select()
		if not focus.is_empty() and focus.get("tag","")==item.tag:shelves+=1
	ok(shelves==c.gear.size(),"bikes within reach "+str([shelves,c.gear.size()]))
	var rack=e.lane.groups[201].filter(func(i):return i.kind=="bike")
	if rack.is_empty():return
	var item=rack[0]
	face(item.visitor,item.pos)
	await frames(4)
	key(KEY_E)
	ok(c.moving and w.riding() and not g.arms.visible,"unlock cycle")
	if not c.moving:return
	await frames(2)
	place(Vector3(7008,2.62,1480))
	c.yaw=PI
	c.desired=PI
	c.latest=g.player.position
	await frames(37,[KEY_W])
	ok(c.speed>1. and g.player.position.z>1480.2,"cycle pedals")
	w.motion(Vector2(263.,.0))
	await frames(26,[KEY_W])
	ok(absf(wrapf(c.yaw-PI,-PI,PI))>.22,"cycle follows mouse")
	key(KEY_F)
	ok(c.bell>.0,"cycle bell")
	await frames(47,[KEY_SPACE])
	ok(absf(c.speed)<.01,"cycle brakes")
	key(KEY_E)
	await frames(2)
	ok(not c.moving and not w.riding() and c.body.visible and g.arms.visible,"park cycle and walk")
	var pos=c.body.position
	var data=c.state()
	c.restore({})
	c.restore(data)
	await frames(2)
	ok(c.body.position.distance_to(pos)<.01 and c.meters>.2 and c.kickstand.collision_layer==1,"parked bike restored")
	face(g.player.position,c.body.position+Vector3.UP*.85)
	key(KEY_E)
	ok(c.moving and c.kickstand.collision_layer==0,"retrieve parked bike")
	if c.moving:
		var ride=c.state()
		c.restore(ride)
		await frames(2)
		ok(c.moving and c.body.visible,"restore on saddle")
	w.travel(201)
	await frames(4)
	ok(not c.moving and g.arms.visible,"transfer safely ends ride")
	ok(not c.available(item) and c.body.position.distance_to(item.origin)>8.,"rack vacant while parked away")
	c.clear()
	await frames(2)
	ok(c.available(item) and c.source.is_empty(),"return rental to original rack")

func sidewalk():
	var stands=e.stands
	var board=e.board
	var chosen={}
	var reach={}
	var miss={}
	for x in e.lane.items:
		if not x.kind in e.lane.BUSINESS:continue
		face(x.visitor,x.pos)
		var p=e.activities.select()
		if p.get("tag","")==x.tag:
			if not chosen.has(x.kind):chosen[x.kind]=x
			reach[x.kind]=1+reach.get(x.kind,0)
		else:
			miss[x.kind]=1+miss.get(x.kind,0)
			var vec=x.pos-g.cam.global_position
			var hit=g.ray(g.cam.global_position,vec.normalized(),maxf(.02,vec.length()-.87))
			print("CROWDED ",x.tag," ",x.kind," ",x.visitor," ",p.get("type","")," ",p.get("tag","")," ",hit.get("collider","none"))
	print("SIDEWALK ",reach," missed ",miss)
	ok(miss.is_empty(),"all reserved positions usable")
	for k in e.lane.BUSINESS:ok(chosen.has(k),"interaction in reach "+k)
	if chosen.size()!=e.lane.BUSINESS.size():return
	for kind in ["xiangqi","weiqi"]:
		var row=chosen[kind]
		w.travel(row.town)
		face(row.visitor,row.pos)
		key(KEY_E)
		ok(g.page=="stone","sit down "+kind)
		if g.page!="stone":continue
		var q=board.current
		if kind=="xiangqi":
			g.action("stone_pos_64")
			g.action("stone_pos_67")
		else:g.action("stone_pos_40")
		for i in 132:
			board.step(.05)
			if not board.thinking():break
		ok(q.history.size()==2 and q.turn==1,"move and reply "+kind)
		key(KEY_ESCAPE)
		key(KEY_E)
		ok(g.page=="stone" and board.current.history.size()==2,"resume same table "+kind)
		key(KEY_Z)
		ok(board.current.history.is_empty(),"undo both moves "+kind)
		key(KEY_H)
		for j in 132:
			board.step(.05)
			if not board.thinking():break
		ok((q.hint.x>=0 if kind=="xiangqi" else q.hint>=0),"board suggestion "+kind)
		key(KEY_E)
		ok(g.page=="","stand up from "+kind)
	var grill=chosen.grill
	w.travel(grill.town)
	face(grill.visitor,grill.pos)
	var saved=g.cam.global_transform
	key(KEY_E)
	var cook=stands.cook
	ok(g.page=="cookfire" and cook.busy,"cook on the grill")
	if cook.busy:
		key(KEY_P)
		cook.step(.134)
		ok(cook.pause and cook.time==32.,"grill pause")
		key(KEY_R)
		ok(not cook.pause and g.page=="cookfire","restart without losing camera")
		for i in 1400:
			cook.step(.016667)
			for j in 3:
				var t=cook.timers[j]
				if t.side==0 and t.heat[0]>=.746:key(KEY_1+j)
			if i%4==0:key(KEY_SPACE)
			if cook.ready:break
		ok(cook.score==3 and cook.ready and stands.paid(grill),"perfect order")
		var cash=g.scrap
		cook.finish()
		ok(cash==g.scrap,"no duplicate reward")
		key(KEY_ESCAPE)
		ok(not cook.busy and g.page=="" and g.arms.visible and g.cam.global_position.distance_to(saved.origin)<.083,"release cooking view")
	var parcel=chosen.locker
	face(parcel.visitor,parcel.pos)
	var jobs=stands.total
	key(KEY_E)
	key(KEY_E)
	ok(stands.total==jobs+1 and stands.paid(parcel),"one parcel per town per day")
	var weather=w.weather.level
	w.weather.level=.9
	var tea=chosen.drying
	face(tea.visitor,tea.pos)
	key(KEY_E)
	ok(stands.working.is_empty() and not stands.paid(tea),"suspend sun drying in rain")
	w.weather.level=weather
	var work=chosen.tractor
	face(work.visitor,work.pos)
	key(KEY_E)
	ok(not stands.working.is_empty(),"start field work")
	g.player.position.x+=2.
	stands.step(.37)
	ok(stands.working.is_empty() and not stands.paid(work),"cancel when moving")
	face(work.visitor,work.pos)
	key(KEY_E)
	stands.step(10.)
	ok(stands.paid(work),"finish for rice")
	for kind in ["tea","folding","beach"]:
		var chair=chosen[kind]
		face(chair.visitor,chair.pos)
		key(KEY_E)
		ok(not e.activities.sit.is_empty(),"sit "+kind)
		key(KEY_E)
		ok(e.activities.sit.is_empty(),"stand "+kind)
	w.travel(201)
	await frames(6)

func mouse_ev(m,p:Vector2,button:int,press=true):
	var click=InputEventMouseButton.new()
	click.position=g.hud.origin+p
	click.pressed=press
	click.button_index=button
	click.factor=1.
	g._input(click)

class MapPaper:
	var cn=null
	var mouse=Vector2(-1.,-1.)
	var nums=null
	var strokes=0
	func draw_texture_rect_region(_tex,_dst,_src,_col):strokes+=1
	func draw_line(_a,_b,_t,_w,_aa=true):strokes+=1
	func draw_dashed_line(_a,_b,_t,_w,_dash):strokes+=1
	func draw_polyline(_a,_t,_w,_smooth):strokes+=1
	func draw_rect(_r,_t):strokes+=1
	func draw_circle(_p,_r,_c):strokes+=1
	func draw_colored_polygon(_poly,_t):strokes+=1
	func txt(_s,_x,_y,_fs,_c,_font=null,_align=0,_shadow=false):strokes+=1

func check_street_map(m):
	var d=m.directory
	var pen=MapPaper.new()
	m.go(m.points[201],48.)
	d.batches(pen)
	d.draw_labels(pen,[],Vector2.ZERO)
	ok(d.total>340 and pen.strokes>93 and d.lit.size()>4 and d.signs.size()>5,"city directory and crossings "+str([d.total,pen.strokes,d.lit.size(),d.signs.size()]))
	var count=d.lit.size()
	for i in count:
		var item=d.lit[i]
		var hit=d.find(item.p)
		if hit.is_empty() or hit.id!=item.row.id:
			ok(false,"pick street marker "+str(i))
			break
	var entry=d.lit.front() if not d.lit.is_empty() else {}
	if not entry.is_empty():
		pen.mouse=entry.p
		d.batches(pen)
		d.draw_labels(pen,[],Vector2.ZERO)
		ok(d.hint.get("id",-1)==entry.row.id,"inspect a street marker")
		m.pick(entry.p)
		ok(m.pin_visible() and m.pin==entry.row.p and d.label(m.pin)==entry.row.title,"navigate to a specific entrance")
		m.pick(entry.p)
		ok(not m.pin.is_finite(),"toggle destination off")
	for j in 6:
		key(KEY_L)
		d.batches(pen)
		var valid=d.selected==posmod(j+1,6)
		for row in d.visible_rows:
			if d.selected>0 and d.selected!=row.category:valid=false
		ok(valid,"filter map layer "+str(j))
	for idx in 3:
		var docks=e.passage.docks
		var q=w.xy(docks.terminals[idx] if idx<2 else docks.quay[idx])
		m.go(q,26.)
		d.batches(pen)
		d.draw_labels(pen,[],Vector2.ZERO)
		var wharf=d.find(m.proj(q))
		ok(wharf.get("category",0)==4 and wharf.get("p",Vector2.ZERO)==q,"label boat terminal "+str(idx))
	m.go(Vector2(-2901.,5247.),8.)
	d.batches(pen)
	ok(d.paths.size()==2 and m.zoom==8.,"hiking paths visible")
	m.go(Vector2(-3672,6076),48.)
	d.batches(pen)
	ok(not d.visible_rows.is_empty(),"cave on map")
	key(KEY_0)

func map_survey():
	var m=e.atlas.world
	var risk=preload("res://scripts/regional_threat.gd")
	key(KEY_M)
	await frames(4)
	key(KEY_0)
	ok(m.shown_now() and m.tab==0 and m.ids.size()==w.NAMES.size()+w.Isles.CENTRES.size()+Sites.TOWNS.size()+4+m.Sun.LIST.size() and m.points.has(110) and m.points.has(317),"both surveys, academy and islands on one map")
	ok(m.span.has_point(m.points[0]) and m.span.has_point(m.points[232]),"port and north city share coordinates")
	for id in [0,19,24,25,35,103,201,219,225,232]:
		ok(m.invert(m.proj(m.points[id])).distance_to(m.points[id])<.005,"map round trip "+str(id))
	var at=m.proj(m.points[201])+Vector2(41.,33.)
	var world_point=m.invert(at)
	for j in 5:mouse_ev(m,at,MOUSE_BUTTON_WHEEL_UP)
	ok(m.zoom>2.5 and m.invert(at).distance_to(world_point)<.01,"zoom anchored to mouse")
	var previous=m.focus
	mouse_ev(m,at,MOUSE_BUTTON_LEFT)
	var motion=InputEventMouseMotion.new()
	motion.position=at+g.hud.origin+Vector2(100,0)
	g._input(motion)
	mouse_ev(m,at+Vector2(100,0),MOUSE_BUTTON_LEFT,false)
	ok(m.focus.x<previous.x-30. and absf(previous.y-m.focus.y)<.01,"drag and release without selecting")
	key(KEY_0)
	mouse_ev(m,m.proj(m.points[224]),MOUSE_BUTTON_RIGHT)
	ok(m.pin_visible() and m.pin.distance_to(m.points[224])<.01,"free map waypoint")
	var saved=e.state()
	e.restore({})
	ok(not m.pin.is_finite(),"empty slot clears waypoint")
	e.restore(saved)
	ok(m.pin_visible() and m.pin.distance_to(m.points[224])<.01,"waypoint survives save")
	key(KEY_DELETE)
	ok(not m.pin.is_finite(),"clear wayfinding")
	key(KEY_4)
	ok(m.tab==5 and m.current()==224 and m.zoom>1.,"district shortcut")
	key(KEY_B)
	key(KEY_C)
	ok(e.atlas.bus_layer and m.show_risk,"transit and hazard filters")
	key(KEY_B)
	key(KEY_C)
	m.select(19)
	ok(m.current()==19 and not e.atlas.active,"seamless north selection")
	m.select(201)
	ok(e.atlas.active and m.current()==201,"seamless city selection")
	check_street_map(m)
	key(KEY_0)
	key(KEY_M)
	ok(g.page=="","close chart")
	for p in [Vector2(6508,1588),Vector2(7189,1211),Vector2(10108,1495),Vector2(12802,748)]:
		var pos=Vector3(p.x,w.height(p.x,p.y),p.y)
		ok(w.relay.safe(pos) and risk.level(w,pos)==0 and not w.threat.can_spawn(pos) and w.wildlife._protected(pos),"protected streets "+str(p))
	ok(risk.outer(Vector2(-1922,-2538),false)>risk.outer(Vector2(5711,1649),false),"northern exposure differs")
	ok(risk.outer(Vector2(5922,1869),true)>risk.outer(Vector2(5922,1869),false),"night changes exposure")
	var original=g.testing
	g.testing=false
	w.hearth.mix_sound(.016)
	g.testing=original

func score_checks():
	var band=w.score
	var paths={}
	for theme in band.TITLES:
		var file=band.path(theme)
		var music=load(file)
		ok(music!=null and music.get_length()>9. and not paths.has(file),"independent music "+theme)
		paths[file]=true
	var playlist={}
	for spot in [Vector2(6728,1139),Vector2(5096,1152),Vector2(2784,5088),Vector2(11664,-264),Vector2(-2328,-3576),Vector2(-536,2304),Vector2(-680,-1740),Vector2(-2456,252),Vector2(190,855),Vector2(9136,2368),Vector2(-921,139),Vector2(10016,-2096),Vector2(5440,-2208)]:
		playlist[band.region(spot)]=true
	ok(band.region(Vector2(-2936,4936))=="brisa" and band.region(Vector2(-1984,4936))=="quinta","island coast and vineyard tracks")
	ok(playlist.size()>=12 and band.region(Vector2(5400,-2221))!=band.region(Vector2(9998,-2111)),"different region themes "+str(playlist.keys()))
	ok(w.weather.snow(Vector3(9993.,185.,-2081.))<.05 and w.weather.snow(Vector3(11168.,781.,-3152.))>.9,"alpine snow follows elevation")
	var original=w.soundtrack
	var home=g.player.position
	w.soundtrack=true
	band.step(.01,true)
	ok(band.selected=="east_city","city theme at home")
	for i in 70:band.step(.05,true)
	var player=band.voices[0]
	ok(is_equal_approx(player.gain,1.) and player.node.stream.loop,"playing at unity and looping")
	g.player.position=Vector3(6199,2,1120)
	band.prior=g.player.position
	band.step(.3,true)
	ok(band.selected=="east_city","ignore brief boundary crossing")
	for i in 42:band.step(.05,true)
	var power=.0
	var audible=0
	for voice in band.voices:
		if voice.gain>.001:audible+=1
		power+=pow(sin(voice.gain*PI*.5),2.)
	ok(band.selected=="jiangnan" and audible==2 and absf(power-1.)<.012,"equal power overlap")
	g.player.position=home
	band.step(.01,true)
	ok(band.selected=="east_city","teleport skips border delay")
	w.soundtrack=false
	for i in 25:band.step(.05,true)
	ok(band.mix_level<=.0001 and player.node.stream_paused,"mute pauses live track")
	band.stop()
	w.soundtrack=original

func gatehouses():
	var guard=e.guard
	ok(guard.gates.size()==3 and guard.walls.metres>1630.,"two complete perimeters")
	var cash=g.scrap
	g.scrap=160
	for post in guard.gates:
		w.travel(post.id)
		var tr=post.mat
		var tag=" "+post.title
		place(tr*Vector3(0,.16,0))
		await frames(4)
		ok(post.lift==1. and post.green,"overlap never closes"+tag)
		ok(g.ray(tr*Vector3(0,1.,-2.),tr.basis.z,4.).is_empty(),"open lane"+tag)
		place(tr*Vector3(1.3,.18,15.))
		await frames(3)
		# Country services may have reserved the lane for through traffic.
		guard.move(post,.0,true)
		for x in [-1.1,.0,1.1]:
			ok(not g.ray(tr*Vector3(x,1.,-2.),tr.basis.z,4.).is_empty(),"closed collision"+tag+str(x))
		place(post.desk+tr.basis*Vector3(0,.19,.62))
		await frames(4)
		ok(guard.closest(true)==post and not guard.prompt().is_empty(),"control box reach"+tag)
		key(KEY_E)
		await frames(1)
		ok(g.page=="checkpoint","open checkpoint"+tag+" got "+g.page)
		if g.page!="checkpoint":
			g.menu("")
			continue
		var v=guard.settings[post.id]
		var initial=v.policy
		key(KEY_1)
		ok(v.policy==(initial+1)%3,"fire modes"+tag)
		v.cell=.0
		key(KEY_2)
		ok(v.cell==guard.capacity(v),"spare battery"+tag)
		key(KEY_3)
		ok(v.installed and v.cell==176.,"doubled charging"+tag)
		key(KEY_ESCAPE)
		var snapshot=guard.state()
		guard.restore({})
		ok(guard.settings[post.id].policy==1 and not guard.settings[post.id].installed,"guard default migration"+tag)
		guard.restore(snapshot)
		guard.prime()
		ok(guard.settings[post.id].policy==v.policy and guard.settings[post.id].installed,"persistent control state"+tag)
	g.scrap=cash
	guard.restore({})
	w.travel(201)
	await frames(5)

func ship_radio():
	w.travel(215)
	var visits=e.visits
	var start=Vector3(8874.,2.68,2436.264)
	place(start)
	g.yaw=PI*.5
	await frames(5)
	await frames(159,[KEY_W])
	await frames(6)
	var deck=g.player.position
	ok(deck.x<8861.45 and deck.x>8856. and absf(deck.y+1.18)<.19,"walk from dock up the gangway and onto deck "+str(deck))
	g.yaw=-PI*.5
	await frames(177,[KEY_W])
	ok(g.player.position.x>8872.7 and absf(g.player.position.y-2.5)<.18,"walk back to quay "+str(g.player.position))
	var receiver=visits.items.radio
	face(receiver.at,receiver.aim)
	await frames(4)
	ok(visits.find()==receiver,"working deck receiver accessible")
	key(KEY_E)
	await frames(2)
	ok(g.page=="visit" and visits.page=="radio","ship signal tuner")
	if g.page=="visit":
		var rx=visits.active
		key(KEY_SPACE)
		ok(g.page=="visit" and rx.known.is_empty(),"cannot accept noise")
		for j in [2,1,0]:
			key(KEY_1+j)
			rx.dial=rx.BANDS[j]
			for k in 38:visits.step(.038)
			ok(rx.lock_on==1. and j in rx.known,"received service "+str(j))
		key(KEY_SPACE)
		ok(g.page=="" and w.boat.watch.assignment in [0,1,2] and e.atlas.destination==231,"service linked to departure port")
		var snapshot=visits.state()
		visits.restore({})
		ok(rx.known.is_empty(),"migrate blank radio")
		visits.restore(snapshot)
		ok(rx.known.size()==3,"radio memory restored")
	e.atlas.destination=-1
	g.menu("")
	w.travel(201)
	await frames(4)

func enter_visit(kind):
	var book=e.visits
	if not book.items.has(kind):
		ok(false,"missing attraction "+kind)
		return false
	var item=book.items[kind]
	w.travel(item.town)
	face(item.at+Vector3.UP*.081,item.aim)
	await frames(7)
	ok(g.player.is_on_floor() and g.player.position.distance_to(item.at)<.38,"visit on solid ground "+kind+" "+str(g.player.position))
	ok(book.find()==item and not e.prompt().is_empty(),"attraction nearby "+kind)
	key(KEY_E)
	await frames(3)
	var reached=book.page==kind and g.page=="visit"
	ok(reached,"interact with "+kind+" got "+g.page)
	if not reached:g.menu("")
	return reached

func firing(kiln,dt,seconds):
	var count=ceili(seconds/dt)
	for i in count:
		if kiln.mode!=1:break
		var target=kiln.TARGETS[kiln.phase]
		var projected=kiln.heat+kiln.rate*.43
		if kiln.wood<.46:kiln.action("fire_go")
		var mode=3 if projected<target-5. else (0 if projected>target+4. else 1)
		if kiln.air!=mode:kiln.action("fire_open" if kiln.air<mode else "fire_shut")
		kiln.step(dt)

func ceramic_practice():
	var book=e.visits
	var cash=g.scrap
	g.scrap=160
	var snap=book.state()
	var old=w.hour
	var day=w.night_count
	var original=g.cheats[2]
	g.cheats[2]=false
	if await enter_visit("porcelain"):
		var paper=book.active
		key(KEY_SPACE)
		ok(paper.prints.is_empty() and paper.missing>0,"copy seal requires all six measurements")
		for j in 3:
			key(KEY_1+j)
			ok(paper.design==j,"choose museum pattern "+str(j))
			for i in 6:
				var target=paper.DESIGN[j][i]
				var pos=Vector2(paper.CENTER+target,paper.TOP+i*paper.GAP)+g.hud.origin
				var ev=InputEventMouseButton.new()
				ev.position=pos
				ev.button_index=MOUSE_BUTTON_LEFT
				ev.pressed=true
				g._input(ev)
				ev.pressed=false
				g._input(ev)
			key(KEY_SPACE)
			await frames(1)
			ok(j in paper.prints and paper.missing==0,"traced pattern "+str(j))
		g.action("profile_pin")
		ok(g.page=="" and e.atlas.destination==230,"route from museum to kiln")
		var tray=book.state()
		book.restore({})
		book.restore(tray)
		ok(paper.prints.size()==3,"persistent museum journal")
	if await enter_visit("kiln"):
		var kiln=book.active
		ok(kiln.shape==2,"latest drawing selected at workshop")
		key(KEY_Q)
		key(KEY_Q)
		key(KEY_SPACE)
		ok(kiln.mode==1 and kiln.shape==0 and g.scrap==152,"load glaze and charge only once")
		key(KEY_P)
		kiln.step(.5)
		ok(kiln.paused and kiln.at<.07,"kiln pause")
		key(KEY_SPACE)
		firing(kiln,.025,10.)
		var before=kiln.at
		key(KEY_ESCAPE)
		var st=book.state()
		book.restore({})
		book.restore(st)
		ok(kiln.paused and kiln.mode==1 and absf(kiln.at-before)<.001 and kiln.shape==0,"preserve live firing")
		if await enter_visit("kiln"):
			key(KEY_SPACE)
			firing(kiln,.05,29.)
			await frames(1)
			ok(kiln.mode==2 and kiln.grade>=2 and kiln.paid>35 and g.scrap==152+kiln.paid,"good firing "+str([kiln.grade,kiln.passed,kiln.paid]))
			var lodged=g.scrap
			key(KEY_SPACE)
			ok(kiln.mode==0 and g.scrap==lodged and kiln.batch==1,"no second sale on result")
			key(KEY_SPACE)
			for i in 761:
				if kiln.mode!=1:break
				kiln.air=3
				if kiln.wood<.71:kiln.action("fire_go")
				kiln.step(.05)
			ok(kiln.grade<=1 and kiln.hot>5. and kiln.mode==2,"glaze damaged by sustained overheating")
			key(KEY_ESCAPE)
	g.menu("")
	g.scrap=cash
	g.cheats[2]=original
	w.hour=old
	w.night_count=day
	e.atlas.destination=-1
	book.restore(snap)
	w.travel(201)
	await frames(5)

func watch_stars():
	var book=e.visits
	var snap=book.state()
	var old=w.hour
	var day=w.night_count
	var cash=g.scrap
	var before=g.health
	var pantry=w.hamlets.supper
	var saved_stack=pantry.stock.duplicate()
	var warm=w.hearth.trades.heat
	var saved_cold=w.cold
	w.hour=11.
	if await enter_visit("observatory"):
		var lens=book.active
		key(KEY_SPACE)
		ok(not lens.request and lens.archive,"daylight virtual sky, no empty exposure")
		for i in 3:
			key(KEY_C)
			key(KEY_1+i)
			var ev=InputEventMouseButton.new()
			ev.position=g.hud.origin+lens.CENTER+lens.POS[i]*lens.R
			ev.button_index=MOUSE_BUTTON_LEFT
			ev.pressed=true
			g._input(ev)
			ev.pressed=false
			g._input(ev)
			key(KEY_R)
			key(KEY_SPACE)
			ok(lens.ideal==i and lens.focused() and lens.request,"center telescope "+str(i))
			for t in 43:book.step(.05)
			ok(i in lens.file,"captured studied target "+str(i))
		key(KEY_SPACE)
		for t in 43:book.step(.05)
		ok(g.scrap==cash+54 and lens.file.size()==3 and lens.evening==0,"one sky atlas reward")
		key(KEY_H)
		ok(absf(w.hour-21.5)<.015,"observatory night session")
		key(KEY_ESCAPE)
		ok(not lens.lens.visible and g.page=="","close eyepiece")
		var chart=book.state()
		book.restore({})
		book.restore(chart)
		ok(lens.file.size()==3,"astronomy notebook on disk")
	w.hour=23.88
	if await enter_visit("onsen"):
		var seat=book.active
		var h0=w.weather.now()
		g.health=g.maxhp()-32.
		g.stamina=5.
		w.cold=59.
		w.hearth.trades.heat=.0
		var count=pantry.amount("tea")
		if count>0:pantry.take("tea",count)
		key(KEY_T)
		ok(not seat.cup and pantry.amount("tea")==0,"no free tea")
		pantry.add("tea",2)
		key(KEY_T)
		key(KEY_T)
		ok(seat.cup and pantry.amount("tea")==1 and w.hearth.trades.heat==480.,"one cup uses one stored leaf")
		key(KEY_SPACE)
		for t in 45:book.step(.05)
		key(KEY_SPACE)
		var paused=seat.progress
		for t in 5:book.step(.05)
		ok(g.cam.global_position.distance_to(seat.seat)<.02 and seat.progress==paused and paused>.0 and w.cold>.0,"seated beside water with suspendible rest")
		key(KEY_SPACE)
		for t in 140:book.step(.05)
		ok(not seat.play and absf(w.weather.now()-h0-.25)<.01 and seat.today==w.night_count and w.night_count==day+1,"fifteen minute footbath through midnight")
		ok(g.stamina==100. and g.health==g.maxhp()-6. and w.cold==.0 and w.hearth.trades.heat==480.,"restore health and preserve stronger warmth")
		key(KEY_ESCAPE)
		ok(g.cam.position.y>1.56 and g.cam.position.y<1.74,"stand up again")
		var memo=book.state()
		book.restore({})
		book.restore(memo)
		if await enter_visit("onsen"):
			key(KEY_SPACE)
			key(KEY_T)
			ok(not seat.play and pantry.amount("tea")==1,"no repeat benefit after save and load")
			key(KEY_ESCAPE)
	g.menu("")
	book.restore(snap)
	w.hour=old
	w.night_count=day
	g.scrap=cash
	g.health=before
	w.hearth.trades.heat=warm
	w.cold=saved_cold
	pantry.stock=saved_stack
	w.travel(201)
	await frames(4)

func airport_wayfinding():
	var survey=e.atlas.world
	var flight=w.flight
	var Air=preload("res://scripts/airways.gd")
	key(KEY_M)
	key(KEY_6)
	ok(survey.tab==7 and survey.current()==241 and 143 in survey.rows,"island shortcut includes airfield")
	for i in 3:
		var airport=141+i
		survey.select(airport)
		key(KEY_SPACE)
		ok(survey.current()==airport and w.airways.choice==4+i and Air.Field.pin(w)==airport and survey.target_id()==airport,"aviation pin "+str(airport))
		var old=w.airways.state()
		w.airways.pick(-1)
		w.airways.restore(old)
		ok(w.airways.choice==4+i,"airway choice load "+str(i))
		key(KEY_ENTER)
		await frames(9)
		ok(g.page=="" and flight.nearby() and flight.grounded and w.relay.safe(g.player.position),"arrive beside aircraft "+str(airport)+" "+str(g.player.position))
		key(KEY_E)
		await frames(3)
		ok(flight.active,"board from runway entrance "+str(airport))
		key(KEY_M)
		await frames(2)
		survey.select(airport)
		key(KEY_A)
		ok(survey.current()==([142,143,31])[i],"cycle while seated "+str(i))
		key(KEY_SPACE)
		ok(Air.Field.pin(w)==([142,143,31])[i],"actual selected autopilot airport "+str(i))
		key(KEY_SPACE)
		ok(w.airways.choice==-1 and survey.target_id()==-1,"cancel approach "+str(i))
	key(KEY_0)
	g.menu("")
	w.travel(201)
	await frames(4)

func signal_watch():
	var lantern=e.visits.modes.lantern
	var data=lantern.state()
	var balance=g.scrap
	var chart=e.atlas.world
	var before=chart.pin
	lantern.restore({})
	w.travel(242,true)
	await frames(5)
	ok(lantern.scan()==null and e.walks.closest==242,"postcard before distress call")
	for i in [2,0,1,2]:
		var site=lantern.points[i]
		face(site.at+Vector3.UP*.073,site.aim)
		await frames(8)
		var close=lantern.scan()
		ok(close!=null and close.part==i and g.player.position.distance_to(site.at)<.38 and g.player.is_on_floor(),"reach "+site.title+" "+str(g.player.position))
		key(KEY_E)
		await frames(2)
		ok(e.visits.active==lantern and lantern.part==i,"open "+site.title)
		if e.visits.active!=lantern:
			g.menu("")
			continue
		if i==0:
			ok(lantern.book and lantern.stage==1,"read watch log")
			key(KEY_P)
			ok(g.page.is_empty() and chart.pin==w.xy(lantern.points[1].at),"show box on chart")
		elif i==1:
			for n in 3:
				key(KEY_SPACE)
				for j in 8:lantern.step(.05)
			key(KEY_A)
			var temp=lantern.state()
			g.menu("")
			lantern.restore({})
			lantern.restore(temp)
			ok(lantern.ring==7 and lantern.wind>.5 and lantern.stage==1,"keep lens adjustment and crank charge")
			key(KEY_E)
			for n in 2:
				key(KEY_SPACE)
				for j in 11:lantern.step(.05)
			ok(lantern.stage==1 and lantern.wind>.99,"charging alone cannot focus the lamp")
			key(KEY_A)
			key(KEY_A)
			for n in 32:lantern.step(.05)
			ok(lantern.stage==2 and lantern.power>.99,"lens reaches focus")
			key(KEY_P)
			ok(g.page.is_empty() and chart.pin==w.xy(lantern.points[2].at),"show tripod on chart")
		elif lantern.stage<2:
			key(KEY_E)
			ok(lantern.stage==0,"signal remains dark without lens")
		else:
			var ray=PhysicsRayQueryParameters3D.create(g.cam.global_position,lantern.Art.TENDER+Vector3.UP*5.32)
			ray.exclude=[g.player.get_rid()]
			var hit=g.get_world_3d().direct_space_state.intersect_ray(ray)
			ok(hit.is_empty(),"real sight line through sea arch "+str(hit.get("position","")))
			key(KEY_SPACE)
			ok(lantern.count==0 and lantern.stage==2,"off-axis flash missed")
			for j in 20:lantern.step(.05)
			for j in 10:key(KEY_D)
			ok(lantern.corrected(),"line up with boat")
			key(KEY_2)
			ok(lantern.count==0 and lantern.stage==2,"wrong code restarts signal")
			for j in 22:lantern.step(.05)
			key(KEY_1)
			var half=lantern.state()
			g.menu("")
			lantern.restore(half)
			key(KEY_E)
			ok(lantern.count==1 and lantern.corrected(),"reload after the first flash")
			key(KEY_R)
			for rep in 2:
				for n in [0,1,1,0]:
					key(KEY_1+n)
					for j in 21:lantern.step(.05)
				for j in 62:lantern.step(.05)
				ok(lantern.stage==3 and lantern.ack==.0 and g.scrap==balance+lantern.PAY,"ship reply one reward "+str(rep))
			var saved=lantern.state()
			g.menu("")
			lantern.restore(saved)
			ok(lantern.stage==3 and not lantern.art.boat.node.visible,"boat leaves after beacon")
		g.menu("")
	g.scrap=balance
	lantern.restore(data)
	chart.pin=before
	w.travel(201)
	await frames(4)

func rural_visits():
	var r=e.visits.modes.rural
	var pantry=e.activities.pantry
	var stack=pantry.stock.duplicate()
	var old_grape=e.activities.fruit.grape
	var ledger=r.state()
	var now=w.hour
	var day=w.night_count
	w.hour=11.
	var cash=g.scrap
	var prev=-1
	var opened={}
	var sites={}
	var alerts=[]
	for group in [r.stalls,r.grapes]:
		for row in group:
			if prev!=row.town:
				prev=row.town
				w.travel(row.town)
				await frames(4)
			face(row.visitor+Vector3.UP*.041,row.pos)
			await frames(4)
			var focus=e.activities.select()
			var found=focus.get("code","")==row.code
			var legal=g.player.is_on_floor() and g.player.position.distance_to(row.visitor)<.54
			if not found or not legal:
				alerts.append([row.town,row.kind,row.visitor,g.player.position,focus.get("kind",""),focus.get("code",""),legal])
				continue
			if not sites.has(row.town):sites[row.town]=0
			sites[row.town]+=1
			if row.kind=="grape":
				if e.activities.fruit.grape<old_grape+3:
					var count=e.activities.fruit.grape
					key(KEY_E)
					key(KEY_E)
					ok(e.activities.fruit.grape==count+1 and r.stamps.has(row.code),"harvest once "+row.code)
				continue
			if opened.has(row.kind) or row.kind in ["shipment","press","descend","stew"]:continue
			opened[row.kind]=true
			key(KEY_E)
			await frames(2)
			match row.kind:
				"bells":
					if e.visits.active==r:
						for i in 179:r.step(.05)
						var melody=r.CALLS[r.song][1]
						key(KEY_1+(melody[0]+1)%3)
						ok(not r.demo and r.index==0,"wrong chime starts over")
						for note in melody:key(KEY_1+note)
						ok(r.finished and r.scores.has(r.song),"local melody at "+row.title)
					else:ok(false,"open bell rope")
				"hay","sample":
					if e.visits.active==r:
						key(KEY_SPACE)
						for i in 513:
							r.step(.033)
							if absf(r.rate-r.shift)<.081 and r.hold<=.0:key(KEY_SPACE)
							if r.finished:break
						ok(r.finished and r.once.has(row.code),"work shift "+row.kind)
					else:ok(false,"open workshop "+row.kind)
				"mill":
					if e.visits.active==r:
						var before=pantry.amount("flour")
						key(KEY_SPACE)
						for i in 540:
							if i%9==0:
								if r.flow()*r.torque>.486:key(KEY_A)
								elif r.flow()*r.torque<.37:key(KEY_D)
							r.step(.05)
							if r.finished:break
						ok(r.finished and r.once.has(row.code) and pantry.amount("flour")==before+2,"keep mill drive in band")
					else:ok(false,"open mill")
				"ascend":
					ok(g.player.position.y-row.visitor.y>16.,"climb lighthouse")
					key(KEY_E)
					ok(g.player.position.distance_to(row.visitor)<.3,"return from lantern room")
				"table":ok(g.page=="eastshop","terrace meal")
			g.menu("")
	print("VALLEY QA  ",sites," failures ",alerts.size()," ",alerts.slice(0,32))
	ok(alerts.is_empty(),"approach each village interaction")
	ok(r.grapes.size()>=30 and e.activities.fruit.grape==old_grape+3,"three grape clusters in bag")
	ok(opened.has("bells") and opened.has("hay") and opened.has("table"),"mountain stations staffed")
	for kind in ["press","shipment"]:
		for row in r.stalls:
			if row.kind!=kind:continue
			w.travel(row.town)
			await frames(5)
			face(row.visitor+Vector3.UP*.042,row.pos)
			await frames(4)
			key(KEY_E)
			await frames(2)
			ok(e.visits.active==r and r.job==kind,"enter cellar "+kind)
			if e.visits.active==r:
				var n=r.jars
				if kind=="press":
					var fresh=e.activities.fruit.grape
					key(KEY_SPACE)
					key(KEY_SPACE)
					ok(r.taps==1 and e.activities.fruit.grape==fresh,"wait for press return")
					for step in 5:
						for i in 16:r.step(.05)
						key(KEY_SPACE)
					ok(r.jars==n+1 and e.activities.fruit.grape==fresh-3,"bottle a batch")
				else:
					var money=g.scrap
					key(KEY_SPACE)
					ok(g.scrap==money+34 and r.jars==n-1,"sell juice at cellar")
					key(KEY_SPACE)
					ok(g.scrap==money+34,"one delivery per bottle")
			g.menu("")
			break
	var cache=r.state()
	r.restore({})
	r.restore(cache)
	ok(r.stamps.size()==3 and r.scores.size()==1,"remember chime book + harvested fruit")
	g.menu("")
	w.hour=now
	w.night_count=day
	pantry.stock=stack
	e.activities.fruit.grape=old_grape
	r.restore(ledger)
	g.scrap=cash
	w.travel(201)
	await frames(5)

func voyage():
	var ferry=e.passage
	var piers=ferry.docks
	var old_time=w.hour
	var old_day=w.night_count
	var original=ferry.state()
	var shoal=-100.
	for p in ferry.samples:
		for dx in [-6.,0.,6.]:
			shoal=maxf(shoal,w.height(p.x+dx,p.y))
	ok(shoal< -9.52 and ferry.length>1500.,"port to port fairway above "+str(shoal))
	for i in 3:
		var id=[49,241,245][i]
		w.travel(id)
		await frames(6)
		var line=piers.RUNS[i]
		var span=line[-1].x
		var error=.0
		for j in range(1,int(span)*2):
			var z=j*.5
			var q=piers.ramps[i]*Vector3(0.,piers.ramp_y(i,z),z)
			var hit=g.ray(q+Vector3.UP*1.63,Vector3.DOWN,2.46)
			if not hit:
				error=99.
				break
			error=maxf(error,absf(q.y-hit.position.y))
		ok(error<.084,"entire jetty continuous "+str(i)+" dev "+str(error))
		place(piers.markers[i]+Vector3.UP*.22)
		var ahead=piers.ramps[i].basis.z
		g.yaw=atan2(-ahead.x,-ahead.z)
		g.update_cam()
		await frames(9)
		for step in 1610:
			if w.xy(g.player.position).distance_to(w.xy(piers.terminals[i]))<1.94:break
			g.simulate_buttons=[KEY_W]
			g.move_player(1./60.)
		g.simulate_buttons=[]
		ok(g.player.position.distance_to(piers.terminals[i])<2.47,"walk from shore "+str(i)+" landed "+str(g.player.position))
		if i==2:continue
		place(piers.terminals[i]+Vector3.UP*.13)
		await frames(10)
		ok(ferry.nearby()==i and not e.prompt().is_empty(),"walk-on passenger "+str(i))
		key(KEY_E)
		await frames(3)
		ok(ferry.active and w.transit() and not g.arms.visible,"depart "+str(i))
		if not ferry.active:continue
		key(KEY_SPACE)
		ok(ferry.seat==3,"switch to stern view")
		key(KEY_SPACE)
		key(KEY_SPACE)
		ferry.step(32.)
		var old=g.player.position
		var snapshot=ferry.state()
		ferry.stop()
		ferry.restore(snapshot)
		ok(ferry.active and ferry.seat==1 and g.player.position.distance_to(old)<.08 and ferry.speed>8.,"resume crossing "+str(i))
		var paused=ferry.elapsed
		g.menu("pause")
		ferry.step(2.)
		ok(ferry.elapsed==paused,"pause crossing")
		g.menu("")
		if i==0:key(KEY_R)
		else:
			for n in 321:
				if not ferry.active:break
				ferry.step(.5)
		await frames(6)
		ok(not ferry.active and g.player.is_on_floor() and g.player.position.distance_to(piers.terminals[1-i])<.25 and not w.in_water,"dry disembark "+str(i))
		ok(not w.riding() and g.arms.visible and ferry.rides==i+1,"trip credited "+str(i))
	ferry.restore(original)
	w.hour=old_time
	w.night_count=old_day
	w.travel(201)
	await frames(5)

func weigh_market():
	var d=e.visits.modes.weigh
	var a=e.activities
	var pantry=a.pantry
	var ledger=d.state()
	var old_fruit=a.fruit.grape
	var stock=pantry.stock.duplicate()
	var cash=g.scrap
	var now=w.hour
	var day=w.night_count
	w.hour=10.
	var last=0
	var completed={}
	var towns={}
	var unserved=[]
	for row in e.squares.stalls:
		if last!=row.town:
			last=row.town
			w.travel(last)
			await frames(4)
		face(row.visitor+Vector3.UP*.045,row.counter)
		await frames(5)
		var target=a.select()
		if target.get("id",-1)!=row.vendor or not g.player.is_on_floor():
			unserved.append([last,row.title,target.get("kind",""),g.player.position])
			continue
		towns[last]=true
		key(KEY_E)
		var opened=g.page=="eastshop" and a.trade.place.get("id",-1)==row.vendor
		if not opened:
			unserved.append([last,row.title,g.page])
			g.menu("")
			continue
		var i=row.booth
		ok(a.trade.price(a.trade.rows[0])==e.squares.art.PRICES[i],"price agrees with board "+row.title)
		if completed.has(i):
			key(KEY_ESCAPE)
			continue
		key(KEY_Q)
		ok(g.page=="visit" and e.visits.active==d,"scale order "+row.title)
		if e.visits.active!=d:
			g.menu("")
			continue
		var target_grams=d.aim
		var given_bags=d.bags.duplicate()
		var before=g.scrap
		var goods=[pantry.amount("fish"),a.fruit.grape,pantry.amount("flour")][i]
		key(KEY_2)
		key(KEY_SPACE)
		ok(d.served==0 and d.selected==2 and g.scrap==before,"cannot hand in an unsteady order "+row.title)
		key(KEY_ESCAPE)
		var partial=d.state()
		d.restore({})
		d.restore(partial)
		await frames(2)
		key(KEY_E)
		key(KEY_Q)
		ok(e.visits.active==d and d.selected==2 and d.aim==target_grams and d.bags==given_bags,"same order after leaving "+row.title)
		if e.visits.active!=d:
			g.menu("")
			continue
		key(KEY_R)
		for j in 3:
			var bits=d.hint()
			ok(bits>0 and d.mass(bits)==d.aim,"exact solution exists "+row.title+" #"+str(j))
			for b in 6:
				if bits&(1<<b):key(KEY_1+b)
			for t in 25:d.step(.05)
			key(KEY_SPACE)
			key(KEY_SPACE)
			ok(d.served==j+1 and g.scrap==before+(j+1)*13,"paid once after settling "+row.title+" #"+str(j))
			for t in 26:d.step(.05)
		key(KEY_B)
		ok(g.page=="eastshop" and a.trade.place.get("id",-1)==row.vendor,"return to same seller "+row.title)
		key(KEY_Q)
		key(KEY_SPACE)
		ok(d.served==3 and g.scrap==before+39 and [pantry.amount("fish"),a.fruit.grape,pantry.amount("flour")][i]==goods+1,"pay and pantry receipt "+row.title)
		key(KEY_ESCAPE)
		completed[i]=true
	ok(towns.size()==13 and completed.size()==3 and unserved.is_empty(),"served in every square "+str(unserved))
	ok(e.squares.stalls.size()==22 and e.squares.chairs.size()==66 and e.squares.people>=250 and e.squares.blocked.is_empty(),"market layouts, seats and routes")
	var chair=e.squares.chairs[-1]
	var tr=chair[0]
	face(tr*Vector3(.0,.121,-1.3),tr*Vector3(.0,.688,.0))
	await frames(5)
	key(KEY_E)
	ok(not a.sit.is_empty(),"sit at a cafe table")
	if not a.sit.is_empty():key(KEY_E)
	g.menu("")
	w.hour=now
	w.night_count=day
	pantry.stock=stock
	a.fruit.grape=old_fruit
	g.scrap=cash
	d.restore(ledger)

func story_book():
	var f=e.atlas.world.folio
	var all={}
	var order=true
	for z in f.ROUTE.size():
		for id in f.ROUTE[z]:
			if all.has(id) or Sites.zone(id)!=z or f.SUGGEST[id-201].is_empty():order=false
			all[id]=true
	ok(order and all.size()==45 and f.SUGGEST.size()==45,"one itinerary and local tip per stamp")
	key(KEY_M)
	key(KEY_K)
	var active=f.active
	key(KEY_6)
	ok(active and f.region==5 and f.selected==241,"open western isles folio")
	key(KEY_DOWN)
	key(KEY_SPACE)
	ok(not f.active and e.walks.goal==243 and e.atlas.world.current()==243 and g.page=="atlas","mark a view from the folio")
	key(KEY_K)
	key(KEY_ESCAPE)
	ok(not f.active and g.page=="atlas","turn back to atlas")
	e.atlas.link("wild_folio")
	e.atlas.link("wild_folio_line_242")
	key(KEY_ENTER)
	ok(not f.active and e.atlas.world.current()==242,"select cave on map")
	key(KEY_K)
	key(KEY_V)
	await frames(6)
	ok(g.page=="" and e.walks.closest==242,"travel from folio")
	key(KEY_E)
	await frames(103)
	var stamp=e.walks.dates.get(242,[]).duplicate()
	ok(stamp.size()==3 and stamp[0]==w.night_count and stamp[2]!="","first arrival records weather and date")
	var data=e.walks.state()
	e.walks.restore({"stamps":[241,932]})
	ok(e.walks.stamped.size()==1 and not e.walks.dates.has(241),"pre-folio stamp has no invented date")
	e.walks.restore(data)
	ok(e.walks.dates.get(242,[])==stamp and f.count(5)==1,"itineraries persist")
	w.travel(201)
	await frames(4)

func pine_escort():
	var h=e.guard
	var r=h.rescue
	var kits=g.kits
	var cash=g.scrap
	var health=g.health
	var auto=w.outpost.escort
	var config=g.cheats.duplicate()
	var old=h.state()
	g.cheats[4]=false
	g.cheats[3]=false
	g.cheats[2]=false
	var prev=w.night_count
	w.travel(227)
	await frames(6)
	for post in h.gates:
		if post.id!=227:continue
		var name=post.title
		var tr=post.mat
		var policy=h.settings[227]
		policy.policy=0
		place(post.desk+tr.basis*Vector3(.0,.19,.62))
		await frames(5)
		key(KEY_J)
		ok(g.page=="checkpoint","open dispatch "+name)
		key(KEY_6)
		await frames(7)
		var ok_start=r.active and w.in_battle() and g.page=="" and g.player.is_on_floor()
		ok(ok_start,"move to firing platform "+name+" "+str(g.player.position))
		if not ok_start:
			g.menu("")
			r.stop()
			continue
		var q=g.player.position
		w.travel(201)
		ok(not g.save() and g.player.position.distance_to(q)<.8,"no teleport or save while covering "+name)
		var blocked=[]
		for i in 47:
			var p=r.position(-float(i))
			var ray=g.ray(p+Vector3.UP*1.846,Vector3.DOWN,1.58)
			if ray and i>2:blocked.append([i,ray.position])
		for notice in r.INCOMING:
			var p=tr*Vector3(notice[2],0.,notice[3])
			p.y=w.height(p.x,p.z)
			var obstruction=g.ray(p+Vector3.UP*2.1,Vector3.DOWN,1.87)
			if obstruction:blocked.append(["enemy",p,obstruction.position])
		ok(blocked.is_empty(),"clear forest shoulder "+name+" "+str(blocked))
		var line=g.cam.global_position.direction_to(r.position(-23.)+Vector3.UP*1.2)
		ok(g.ray(g.cam.global_position,line,20.).is_empty(),"initial line of fire "+name)
		r.elapsed=.01
		await frames(6)
		ok(r.crew.size()==1 and r.pack.size()==1 and not w.outpost.drone.visible,"first evacuee and pursuer "+name)
		key(KEY_E)
		ok(r.boost>3. and r.cooldown>10.,"sprint on signal "+name)
		key(KEY_J)
		key(KEY_6)
		await frames(3)
		ok(g.page=="" and not w.in_battle() and r.crew.is_empty() and r.pack.is_empty(),"handover to guards "+name)
		key(KEY_J)
		key(KEY_6)
		if not r.active:
			ok(false,"restart escort "+name)
			g.menu("")
			continue
		var starting_kits=g.kits
		var injury=false
		var entry_open=false
		var count=0
		for i in 595:
			if not r.active:break
			r.last_frame=-1
			h.step(.1)
			if r.active:
				for friend in r.crew:
					if friend.hp<100.:injury=true
					if absf(friend.z)<.7 and post.lift>.91:entry_open=true
				for z in r.pack:
					if z.hp<=.0:continue
					if not injury and r.elapsed<17.:continue
					g.swarm.hit(z,9999.,true)
					count+=1
			if i%56==0:await frames(2)
		ok(not r.active and policy.trips>=1 and count==14,"finish after last pursuer "+name+" "+str([count,r.entered,r.elapsed,policy]))
		ok(injury and entry_open,"crew can be injured and gate opened automatically "+name)
		ok(g.kits==starting_kits+(1 if name=="北岗" else 0),"single reward for both shifts per day "+name)
		r.stop()
		if name=="北岗":
			key(KEY_J)
			key(KEY_6)
			r.elapsed=.0
			for i in 502:
				r.last_frame=-1
				h.step(.1)
				if not r.active:break
			ok(not r.active and policy.trips==1,"cannot ignore pursuers without support")
			r.stop()
	g.menu("")
	g.cheats=config
	w.night_count=prev
	g.health=health
	g.scrap=cash
	g.kits=kits
	w.outpost.escort=auto
	h.restore(old)
	w.travel(201)
	await frames(5)
