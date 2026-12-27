extends RefCounted
const Sites=preload("res://scripts/east29_sites.gd")
const Plan=preload("res://scripts/east29_plan.gd")
var w
var g
var atlas
var props
var city
var county
var villages
var squares
var fields
var canopy
var planting
var traffic
var passage
var spans
var life
var activities
var watch
var guard
var visits
var walks
var lane
var cycle
var board
var stands
var visited={}
var nearest=201
var distance=0.
var stepping=false
var warm=false
var progress={}
var welcome=.0
var moments=[]
var view={}
var view_cd=0.

func _init(world):
	w=world
	g=w.g
	props=preload("res://scripts/east29_properties.gd").new(w)
	fields=preload("res://scripts/east29_fields.gd").new(w)
	city=preload("res://scripts/east29_streets.gd").new(w,props,fields)
	spans=preload("res://scripts/east29_spans.gd").new(w)

func build(i):
	match i:
		0,1,2,3:city.build(i)
		4:city.finish()
		5:
			if ResourceLoader.exists("res://scripts/east29_county.gd"):
				county=load("res://scripts/east29_county.gd").new(w,props,fields)
		6:
			passage=preload("res://scripts/east30_passage.gd").new(self)
			villages=preload("res://scripts/east30_pass.gd").new(self)
		7:
			canopy=preload("res://scripts/east29_canopy.gd").new(w,fields)
			lane=preload("res://scripts/east29_lane.gd").new(self)
		8:
			squares=preload("res://scripts/east30_squares.gd").new(self)
			lane.edges.clear()
			villages.finish_ground()
		9:
			planting=preload("res://scripts/east29_planting.gd").new(w,county,props,fields)
		10:
			props.finish()
			fields.schedule()
		11:
			traffic=preload("res://scripts/east29_traffic.gd").new(w)
			atlas=preload("res://scripts/east29_atlas.gd").new(self)
			guard=preload("res://scripts/east30_guard.gd").new(self)
		12:
			if ResourceLoader.exists("res://scripts/east29_life.gd"):
				life=load("res://scripts/east29_life.gd").new(self)
			if ResourceLoader.exists("res://scripts/east29_activities.gd"):
				activities=load("res://scripts/east29_activities.gd").new(self)
		13:
			watch=preload("res://scripts/east29_watch.gd").new(self)
			visits=preload("res://scripts/east30_visit.gd").new(self)
			cycle=preload("res://scripts/east29_cycle.gd").new(self)
			board=preload("res://scripts/east29_board.gd").new(self)
			stands=preload("res://scripts/east29_stands.gd").new(self)
			walks=preload("res://scripts/east29_walks.gd").new(self)
			# Register refuge ellipses in the regional encounter grid. Never
			# feed eastern IDs to the old mail, locator or fast-link arrays.
			for j in Sites.TOWNS.size():
				var id=j+Sites.FIRST
				var center=Sites.pos(id)
				w.hamlets.shelter(center,40. if id<207 else 58.)
			w.hamlets.shelter(Vector2(6728.,1104.),54.)
			for h in props.homes:w.hamlets.shelter(w.xy(h.center),22.)
			print("EAST READY  ",props.lots.size()," buildings, ",props.stores.size()," shops, ",city.utilities.count," street fixtures, ",fields.instances," field objects, ",props.conflicts.size()," lot conflicts")
			if not props.conflicts.is_empty():print("EAST OVERLAP ",props.conflicts.slice(0,10))

func here():
	var p=g.player.position
	return Plan.here(p.x,p.z)

func people_near(p:Vector3,radius:float)->bool:
	return life!=null and life.people_near(p,radius)

func inside(p:Vector3)->bool:
	return Plan.here(p.x,p.z) and not props.interior(p).is_empty()

func kitchen()->String:
	var p=g.player.position
	if not here():return ""
	for a in villages.cabins:
		if not a.spec.has("stove_spot") or a.center.distance_squared_to(p)>340.:continue
		if (a.inv*p).distance_to(a.spec.stove_spot)<2.49:return a.title+"灶台"
	for a in props.homes:
		if a.center.distance_squared_to(p)>230.:continue
		if (a.inv*p).distance_to(a.spec.stove_spot)<2.43:return a.title+"灶台"
	if activities:return activities.kitchen()
	return ""

func state():
	var data={"version":1,"visited":visited.duplicate(),"track":atlas.destination,"traffic":traffic.state()}
	if atlas.world.pin_visible():data["pin"]=atlas.world.pin
	data["passage"]=passage.state()
	data["stands"]=stands.state()
	data["boards"]=board.state()
	data["cycle"]=cycle.state()
	data["walks"]=walks.state()
	data["jingui"]=watch.state()
	data["guard"]=guard.state()
	data["visits"]=visits.state()
	if activities:data["activities"]=activities.state()
	return data

func restore(d):
	if not d is Dictionary:d={}
	visited.clear()
	if d.get("visited") is Dictionary:
		for j in d.visited:
			if Sites.valid(int(j)):visited[int(j)]=true
	var id=int(d.get("track",-1))
	atlas.destination=id if Sites.valid(id) else -1
	atlas.active=false
	var pin=d.get("pin",Vector2.INF)
	atlas.world.pin=pin if pin is Vector2 and pin.is_finite() and preload("res://scripts/range_limits.gd").contains(Vector3(pin.x,.0,pin.y)) else Vector2.INF
	traffic.restore(d.get("traffic",{}))
	stands.restore(d.get("stands",{}))
	board.restore(d.get("boards",{}))
	cycle.restore(d.get("cycle",{}))
	walks.restore(d.get("walks",{}))
	watch.restore(d.get("jingui",{}))
	guard.restore(d.get("guard",{}))
	visits.restore(d.get("visits",{}))
	if activities:activities.restore(d.get("activities",{}))
	passage.restore(d.get("passage",{}))
	if here():
		prime()
		locate()

func prime():
	var p=g.player.position
	w.land.east.contact(w.land,Vector2(p.x,p.z),true)
	w.land.marches.contact(w.land,Vector2(p.x,p.z),true)
	w.land.ibera.contact(w.land,Vector2(p.x,p.z),true)
	w.land.sun.contact(w.land,Vector2(p.x,p.z),true)
	if canopy and canopy.has_method("prime"):canopy.prime(p)
	props.art.stream_at(p,68.)
	fields.load_near(p,36.)
	fields.contact(p)
	guard.prime()


func stop():
	if cycle.moving:cycle.park(true)
	stands.stop()
	walks.stop()
	watch.stop()
	guard.stop()
	visits.stop()
	traffic.stop()
	passage.stop()
	atlas.active=false
	if activities:activities.stop()
	if life:life.stop()
	canopy.stop()
	w.land.marches.stop()
	w.land.ibera.stop()
	w.land.sun.stop()
	fields.stop()
	props.art.sleep()
	if county:county.stop()
	stepping=false
	warm=false
	welcome=.0

func enter(id,scenic=false):
	var row=Sites.TOWNS[id-Sites.FIRST]
	g.player.position=Sites.arrival(w,id)
	g.yaw=deg_to_rad(row[3])
	g.pitch=-.042 if id==201 else -.014
	w.cold=.0
	nearest=id
	visited[id]=true
	if atlas.destination==id:atlas.destination=-1
	welcome=5.7
	var line="E 互动   ·   8 摩托   ·   M 舆图"
	if id==201:line="前面是家    ·    K 东岸异闻簿    ·    0 饭盒"
	elif id<207:line="1 路环线   ·   E 候车    ·    M 舆图"
	g.notice(row[0]+"    /    "+line,5.3)
	if scenic:walks.arrive(id)
	prime()
	city.update_gate(.0,g.player.position)
	locate()

func locate():
	var p=w.xy(g.player.position)
	nearest=Sites.closest(p)
	distance=Sites.pos(nearest).distance_to(p)
	if distance<71. and not visited.has(nearest) and (not w.flight.active or w.flight.agl<75.):
		visited[nearest]=true
		g.points(42)
		g.warning("抵达    /    "+Sites.name_of(nearest)+"    +42 XP")
		g.sound("ping",-7)
	if Sites.valid(atlas.destination) and p.distance_to(Sites.pos(atlas.destination))<11.:
		atlas.destination=-1

func name_of_place():
	if g.player.position.x>14336. and w.sunroad:return w.sunroad.area_name()
	if distance<132.:return Sites.name_of(nearest)
	var p=w.xy(g.player.position)
	if p.x<.0 and p.y>4096.:
		if p.distance_to(Vector2(-1112.,6608.))<370.:return "西屿机场"
		if p.distance_to(Vector2(-2104.,4544.))<239.:return "双海山"
		if p.x< -3444. and p.y>5710.:return "落帆海崖"
		return "西屿海岸"
	if Plan.blocks(p,38.):return "澄湾市"
	if p.y< -1024.:return "湖山边境"
	if p.x>9690.:
		if p.y<950.:return "雾岭山道"
		if p.y<1920.:return "锦江平原"
		if p.y<3390.:return "南窑山"
		return "潮汐湾"
	if p.y>3510.:return "南海群岛"
	if p.y>2270. and p.x<8490.:return "南海航道"
	if p.x<5320. and p.y<820.:return "青岚山道"
	if p.x>7900.:return "东浦新区"
	return "澄江平原"

func step(dt):
	passage.step(dt)
	w.land.east.contact(w.land,w.xy(g.player.position))
	w.land.marches.contact(w.land,w.xy(g.player.position))
	w.land.ibera.contact(w.land,w.xy(g.player.position))
	w.land.marches.step(dt)
	w.land.ibera.step(dt)
	w.land.sun.contact(w.land,w.xy(g.player.position))
	if g.player.position.x>12400.:w.land.sun.step(dt)
	w.land.viaduct.step(dt)
	traffic.step(dt)
	watch.step(dt)
	guard.step(dt)
	var p=g.player.position
	var day=1.-w.land.night
	if not here() and p.x<2090. and p.z<3420.:
		if stepping:
			stepping=false
			fields.stop()
			props.art.sleep()
			canopy.stop()
			if life:life.stop()
		return
	stepping=true
	props.step(dt,day)
	lane.step(dt,day)
	city.step(dt)
	spans.step(dt,day)
	canopy.step(dt)
	fields.step(dt)
	if county:county.step(dt)
	if villages:villages.step(dt,day)
	if here():
		locate()
		welcome-=dt
		if life and not watch.active and not guard.rescue.active:life.step(dt)
		if activities:activities.step(dt)
		visits.walk(dt)
		walks.step(dt)
		stands.step(dt)
	elif passage.on_north_pier():
		if activities:activities.step(dt)
	elif life:
		life.stop()
		if activities and not activities.room.is_empty():activities.stop()

func key(code):
	if guard.rescue.active:
		if code==KEY_E:
			guard.rescue.sprint()
			return true
		if code==KEY_J:return guard.menu()
	if passage.active:return passage.key(code)
	if cycle.moving:return cycle.key(code)
	if traffic.active:return traffic.key(code)
	if not here():return activities.key(code) if passage.on_north_pier() else false
	if code==KEY_J and (watch.menu() or guard.menu()):return true
	if activities and activities.key(code):return true
	return false

func prompt():
	if guard.rescue.active:return ""
	if w.riding() or not stands.working.is_empty():return ""
	if cycle.nearby():return "E   继续骑共享单车"
	var t=passage.prompt()
	if not t.is_empty():return t
	t=guard.prompt()
	if not t.is_empty():return t
	t=visits.prompt()
	if not t.is_empty():return t
	t=traffic.prompt()
	if not t.is_empty():return t
	if not here():return activities.prompt() if passage.on_north_pier() else ""
	t=walks.prompt()
	if not t.is_empty():return t
	t=watch.prompt()
	if not t.is_empty():return t
	if activities:
		t=activities.prompt()
		if not t.is_empty():return t
	if life:return life.prompt()
	return ""

func interact():
	if guard.rescue.active:return true
	if not stands.working.is_empty():return true
	if cycle.nearby():return cycle.borrow({})
	if passage.interact() or guard.menu(true) or visits.interact() or traffic.interact():return true
	if not here():return activities.interact() if passage.on_north_pier() else false
	if walks.interact() or watch.interact():return true
	if activities and activities.interact():return true
	return life!=null and life.interact()

func hud(u):
	if guard.rescue.active:
		guard.rescue.hud(u)
		return
	if activities:activities.draw(u)
	if life:life.draw(u)
	cycle.draw(u)
	stands.draw(u)
	walks.draw(u)
	watch.hud(u)

func badge():
	if guard.rescue.active:return "J    接应巡山队   ·   调整哨炮与交班"
	if guard.closest():return "J    门岗值班室   ·   火力与门禁"
	if watch.near():return "J    金桂苑值班室   ·   守门与自动防御"
	return "M 舆图  %02d / %02d    ·    K 东岸异闻簿"%[visited.size(),Sites.TOWNS.size()]

func pin(u,here_p,heading):
	if walks.guide(u,here_p,heading):return true
	if not Sites.valid(atlas.destination):return false
	var diff=Sites.pos(atlas.destination)-w.xy(here_p)
	var bearing=wrapf(rad_to_deg(atan2(diff.x,-diff.y))-heading,-180.,180.)
	var x=800+clampf(bearing,-50.,50.)*4.7
	u.draw_circle(Vector2(x,65),5,u.AMBER)
	u.txt(("‹   " if bearing< -50. else "")+Sites.name_of(atlas.destination)+"  %d m"%int(diff.length())+("   ›" if bearing>50. else ""),x,89,17,u.AMBER,u.cn,1,true)
	return true
