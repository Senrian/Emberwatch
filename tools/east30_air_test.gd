extends SceneTree
# Independent two-way flight simulator. Only the aircraft, airport furniture
# and three measured terrain grids are loaded. No app save or UI is touched.
const Air=preload("res://scripts/airways.gd")
const Petrel=preload("res://scripts/flight.gd")
const Field=preload("res://scripts/east30_airfield.gd")
const Ibera=preload("res://scripts/east30_ibera.gd")
const March=preload("res://scripts/east30_marches.gd")
const S=preload("res://scripts/east29_sites.gd")
const UP=Vector3.UP
class World:
	extends "res://tools/east30_viaduct_test.gd".World
	const SITES=[Vector2.ZERO,Vector2(330.,108.),Vector2(114.,492.),Vector2(135.,731.),Vector2(446.,561.),Vector2(-242.,281.),Vector2(626.,-368.),Vector2(782.,-512.),Vector2(121.,125.),Vector2(112.,-165.),Vector2(943.,-446.),Vector2(857.,-126.),Vector2(216.,138.)]
	var airways
	var flight
	var testing=true
	var enabled=true
	var cam=Camera3D.new()
	var arms=Node3D.new()
	var torch=Node3D.new()
	var camp={"packs":{"timer":.0}}
	var ads=false
	var sens=1.
	var yaw=.0
	var pitch=.0
	var selected=-1
	var msg_time=.0
	var reload_time=.0
	var rise=.0
	var rescued=0
	var scrap=0
	var building=false
	var ridge
	var marks=0
	var saves=0
	var pressed=[]
	var places={}
	var marches
	var feedback=""
	var query=PhysicsRayQueryParameters3D.new()
	func begin():
		add_child(cam)
		add_child(arms)
		add_child(torch)
		setup()
		marches=March.new(self)
		east.marches=marches
		east.ibera=Ibera.new(self)
		places.k=preload("res://scripts/kit.gd").new(self)
		places.k.mat("timber","wood_table_001",2.5)
		places.k.mat("frost")
		weather.level=.37
		flight=Petrel.new(self,self)
		airways=Air.new(self)
		airways.ports._show(Vector3.ZERO,true)
		query.collision_mask=1
		query.exclude=[player.get_rid()]
	func update_cam():pass
	func down(id):return id in pressed
	func notice(text,_ttl=.0):feedback=text
	func warning(text):feedback=text
	func save():saves+=1
	func points(n):marks+=n
	func sound(_name,_a=.0,_b=.0,_p=null):pass
	func site_name(n):
		if n in Air.EAST_IDS:return Air.TITLES[4+Air.EAST_IDS.find(n)]
		if S.valid(n):return S.name_of(n)
		return "北岸"
	func ray(origin,direction,metres):
		query.from=origin
		query.to=origin+direction*metres
		return get_world_3d().direct_space_state.intersect_ray(query)
	func dispose():
		east.ibera.root.free()
		east.ibera=null
		marches.root.free()
		east.marches=null
		east.viaduct=null

var w=World.new()
var f
var errors=0
var checks=0
var verbose=false

func check(good,text):
	checks+=1
	if good:return
	if errors<19:print("FAIL ",text)
	errors+=1

func _initialize():
	verbose="--detail" in OS.get_cmdline_user_args()
	run.call_deferred()

func tick(dt):
	f.step(dt)
	w.airways.step(dt)
	check(f.pos.is_finite() and is_finite(f.speed),"flight state")
	check(f.speed<=70. and f.speed>=.0,"airspeed")

func counter(id,service):
	var port=w.airways.ports
	var spot=(port.post if service else port.desk)[id-4]
	var step=Vector3.BACK if id==6 else Vector3.RIGHT
	w.player.position=spot+step*1.49-UP*.877
	check(w.airways.desk()==(id+port.SERVICE-4 if service else id),"desk selection "+str(id))
	check(w.airways.prompt()!="" and w.airways.interact(),"walk-up interaction "+str(id))

func depart(id,dt,end=-1):
	var landing=w.airways.arrival(Air.EAST_IDS[id-4])
	counter(id,false)
	if end>=4:
		w.airways.pick(end)
		counter(id,true)
		var mail=w.airways.parcels
		check(mail.stage==mail.SEALED and mail.end==end and not mail.loaded,"dispatch")
		var state=w.airways.state()
		w.airways.restore(state)
		check(mail.stage==mail.SEALED and w.airways.choice==end,"sealed save")
	w.player.position=landing.pos
	w.yaw=landing.yaw
	check(f.nearby() and not f.active and Air.field(f.pos)==id,"arrival "+Air.TITLES[id])
	check(f.interact() and f.active,"board")
	check(f.gear.pod.visible==(id==5),"floats")
	w.pressed=[KEY_W]
	for j in ceili(9.3/dt):
		tick(dt)
		if not f.active:break
	w.pressed.clear()
	if verbose:print("DEPART ",id," ",f.pos," ",f.speed," ",f.agl," ",w.feedback)
	check(f.active and not f.grounded and f.agl>4.,"departure "+str(id))

func route(a,b,dt):
	w.selected=-1
	var mail=w.airways.parcels
	var delivery=a!=b
	depart(a,dt,b if delivery else -1)
	if delivery:check(mail.stage==mail.AIRBORNE,"sealed in flight")
	if not f.active or f.grounded:return
	w.airways.pick(b)
	f.key(KEY_G)
	check(f.autopilot and f.landing_field==b,"tower")
	var phase=-1
	var duration=.0
	var nearest=INF
	var closest=[]
	closest.resize(S.TOWNS.size())
	closest.fill(INF)
	for i in ceili((f.pos.distance_to(Air.CENTRES[b])/29.+152.)/dt):
		if not f.active or not f.autopilot:break
		if delivery:
			w.pressed=[MOUSE_BUTTON_RIGHT] if mail.target(f)!=null else []
			nearest=minf(nearest,f.pos.distance_to(mail.point))
			if verbose and i%17==0 and not f.grounded and f.agl>65.:
				for k in closest.size():
					var q=S.pos(k+S.FIRST)
					closest[k]=minf(closest[k],f.pos.distance_to(Vector3(q.x,w.height(q.x,q.y),q.y)))
		tick(dt)
		if verbose and (phase!=f._final_stage or i%roundi(25./dt)==0):
			print(i," approach ",f._final_stage," ",f.pos," ",f.yaw," ",f.agl," ",f._hint)
			phase=f._final_stage
		if i==164:
			var state=f.save_state()
			var route0=w.airways.state()
			f.load_state(state)
			w.airways.restore(route0)
			check(f.autopilot and f.landing_field==b and w.airways.choice==b,"load during approach")
		duration+=dt
	w.pressed=[]
	if delivery:
		var near_sites=[]
		for k in closest.size():
			if closest[k]<1250.:near_sites.append("%d=%d"%[k+S.FIRST,roundi(closest[k])])
		print("Plate ",a,"/",b," ",mail.plate," ",nearest," ",mail.signed," nearest ",near_sites)
		check(mail.stage==mail.DELIVER and mail.signed,"airmail and plate")
	print(a," → ",b," dt ",dt," ",duration," s stop ",f.pos," ",w.feedback)
	check(f.active and f.grounded and f.speed<.29 and Air.field(f.pos)==b,"arrival strip")
	if not f.active or not f.grounded:return
	check(f.interact(),"request exit")
	if b==5:
		check(f.gear.towing,"taxi to pontoon")
		for i in ceili(67./dt):
			if not f.gear.towing:break
			tick(dt)
			if i==91:
				var state=f.save_state()
				f.load_state(state)
				check(f.gear.towing,"resume taxi")
		check(w.player.position.distance_to(Field.PIER)<.42,"dock at floating station")
	check(f.nearby() and not f.active,"reboard")
	if delivery:
		var scrap=w.scrap
		var score=mail.total
		var earned=mail._reward()
		counter(b,true)
		check(earned>=53 and w.scrap==scrap+earned and mail.total==score+1 and mail.stage==mail.EMPTY,"post reward")
		var state=w.airways.state()
		w.airways.restore(state)
		check(mail.total==score+1 and mail.stage==mail.EMPTY and mail.collection&mail._mask(a,b)!=0,"postmark persists")

func run():
	root.add_child(w)
	w.begin()
	f=w.flight
	await physics_frame
	if "--long" in OS.get_cmdline_user_args():
		for b in [4,5,6]:
			for a in [4,5,6]:route(a,b,.047)
		check(w.airways.parcels.stamps()==6 and w.airways.parcels.collection==238,"complete six")
	elif "--reverse" in OS.get_cmdline_user_args():
		route(5,4,.09)
		route(6,5,.09)
		route(4,6,.09)
	else:
		route(4,5,.09)
		route(5,6,.09)
		route(6,4,.09)
	check(w.airways.visits&112==112,"three mail rewards")
	print("Aviation ",checks," checks ",errors," failures")
	f=null
	w.dispose()
	w.free()
	quit(0 if errors==0 else 1)
