extends SceneTree
const Traffic=preload("res://scripts/east29_traffic.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Car=preload("res://scripts/east29_traffic_car.gd")

class Mock:
	extends Node3D
	var root
	var player=CharacterBody3D.new()
	var cam=Camera3D.new()
	var arms=Node3D.new()
	var geo=StaticBody3D.new()
	var places
	var relay
	var land
	var weather
	var east
	var rivers
	var wayhouse
	var g
	var run=.0
	var night=.0
	var ads=false
	var burst=0
	var clock_s=.0
	var depth=.0
	var binoculars=false
	var in_water=false
	var reload_time=.0
	var pitch=.0
	var yaw=.0
	var testing=true
	var sens=1.
	var wet=.0
	var saved=0
	var keys=[]
	var warn=0
	var person=Vector3.INF
	func _ready():
		g=self
		root=self
		land=self
		weather=self
		east=self
		rivers=self
		wayhouse=self
		places={"k":{"font":SystemFont.new()}}
		add_child(geo)
		add_child(player)
		player.add_child(cam)
		cam.add_child(arms)
	func height(_x,_z):return Plan.BASE
	func riding():return false
	func people_near(p,r):return p.distance_squared_to(person)<r*r
	func deck(_p,y):return y
	func trail(x,_z):return 3.49 if absf(x-5107.)<3. else 21.
	func apron(_x,_z):return false
	func cancel():pass
	func down(code):return code in keys
	func update_cam():
		cam.position=Vector3.UP*1.65
		cam.rotation=Vector3(pitch,yaw,.0)
	func notice(_line,_time=2.):warn+=1
	func sound(_key,_db,_rate=1.,_at=null):pass
	func save():saved+=1

var world=Mock.new()
var traffic
var count=0
var fail=0

func _initialize():
	run.call_deferred()

func check(flag,title):
	count+=1
	if flag:return
	fail+=1
	if fail<14:print("FAIL ",title)

func tick(n=1,d=.035):
	for i in n:
		world.clock_s+=d
		traffic.step(d)
		check(world.player.position.is_finite() and world.cam.global_position.is_finite(),"camera finite")
		if traffic.active:
			check(not world.arms.visible,"hide weapon")
			check(traffic.view.rigs.has(traffic.ride.serial),"ride rig kept live")
			check(traffic.view.rigs[traffic.ride.serial].root.visible,"occupied rig visible")

func near_post(id):
	var p=Stops.POINTS[id]
	var f=Stops.direction(id)
	world.player.position=Vector3(p.x,Plan.BASE+.143,p.y)-Vector3(f.x,.0,f.y)*1.269

func bus_checks():
	for id in Stops.NAMES.size():
		near_post(id)
		tick()
		check(traffic.platform()==id,"station approach")
		check(traffic.prompt().contains(Stops.NAMES[id]),"stop name in prompt")
		check(traffic.interact(),"board")
		check(traffic.active and not traffic.driving and traffic.ride.station==id,"bus state")
		tick(4)
		var v=traffic.ride
		var rig=traffic.view.rigs[v.serial]
		check(rig.windows.size()==5 and rig.doors.size()==4,"two plug doors")
		check(v.door>.79,"open")
		check(absf(rig.doors[1].body.position.z-rig.doors[0].body.position.z)>1.57,"door aperture")
		var data=traffic.state()
		traffic.stop()
		traffic.restore(data)
		tick()
		check(traffic.active and traffic.ride.station==id,"restore bus")
		for j in 4:
			traffic.key(KEY_SPACE)
			tick()
			check(traffic.cabin and traffic.seat==posmod(j+1,4),"seat")
		traffic.key(KEY_V)
		tick()
		check(not traffic.cabin,"external bus camera")
		traffic.key(KEY_D)
		var target=Stops.next(Stops.next(id))
		check(traffic.selected==target,"choose stop")
		traffic.key(KEY_R)
		tick()
		check(not traffic.active and traffic.platform()==target,"fast travel alighting")
		check(world.arms.visible,"restore player")
	near_post(0)
	tick()
	traffic.key(KEY_E)
	tick(76,.096)
	check(traffic.ride.wait<=.0 and traffic.ride.speed>.0,"departure")
	var state=traffic.state()
	traffic.restore(state)
	tick(3)
	check(absf(traffic.ride.s-state.bus.s)<2.,"rolling restore")
	traffic.interact()
	check(traffic.selected==1,"request next")
	traffic.key(KEY_E)
	check(traffic.selected==-1,"cancel next")
	traffic.key(KEY_E)
	for i in 1140:
		if not traffic.active:break
		tick(1,.093)
	check(not traffic.active and traffic.platform()==1,"ordinary alighting")

func car_checks():
	traffic.restore({})
	for id in 2:
		var car=traffic.cars[id]
		world.player.position=car.pos+Vector3(20.,.1,.0)
		tick(2)
		check(traffic.view.rigs.has(car.serial),"first sight from 20 metres")
		world.player.position=car.pos-Vector3.RIGHT.rotated(Vector3.UP,car.yaw)*1.668
		tick(3)
		var proxy=traffic.view.rigs[car.serial].proxy
		check(proxy and proxy.get_meta("vehicle",0)==car.serial,"proxy created after approach")
		check(traffic.nearby()==car,"driver door")
		check(traffic.interact(),"car interaction")
		check(traffic.active and traffic.driving,"driving")
		if not traffic.driving:continue
		tick(4)
		traffic.key(KEY_F)
		traffic.key(KEY_V)
		check(not car.beam and traffic.cabin,"headlights and dashboard")
		world.keys=[KEY_W]
		traffic.motion(Vector2(117.,8.))
		var initial=car.yaw
		tick(34)
		check(car.speed>3.,"acceleration")
		check(angle_difference(initial,car.yaw)<-.081,"mouse steering")
		var data=traffic.state()
		traffic.key(KEY_E)
		check(traffic.active,"interlocked door")
		world.keys=[KEY_SPACE]
		tick(21)
		check(car.speed==.0,"brake")
		traffic.restore(data)
		check(traffic.active and traffic.driving and traffic.cabin and not traffic.ride.beam,"restore cockpit")
		tick()
		traffic.key(KEY_E)
		tick()
		check(not traffic.active,"car dismount")
		check(traffic.nearby()==car,"reboard")
		world.keys.clear()
	traffic.restore({})
	traffic.cars[0].parked(Vector3(5107.,2.5,3458.),.0)
	world.player.position=traffic.cars[0].pos+Vector3.RIGHT*1.72
	tick()
	check(traffic.interact(),"out of town")
	world.keys=[KEY_W,KEY_SHIFT]
	tick(224,.044)
	check(traffic.active and traffic.driving and traffic.ride.pos.z<3337.,"intercity")
	check(traffic.ride.road==1,"rural road")
	var z=traffic.ride.pos.z
	traffic.set_paused(true)
	tick(47)
	check(traffic.ride.pos.z==z,"pause")
	traffic.set_paused(false)
	world.keys.clear()
	traffic.stop()
	tick()

func avoidance():
	var car=traffic.cars[0]
	var start=Vector3(7077.,Plan.BASE,1478.)
	for wetness in [.0,1.]:
		world.wet=wetness
		car.parked(start,.0)
		car.road=1
		car.speed=19.44
		world.person=start+Vector3.FORWARD*19.
		for i in 60:
			car.drive(.033,.0,true,false,false,false,null,traffic.cars)
			car.road=1
			check(car.pos.distance_to(world.person)>car.half+.48,"automatic braking")
		check(car.avoid>.0 or car.speed<.04,"automatic stop")
		var stop_z=car.pos.z
		for i in 26:car.drive(.033,.0,false,true,false,false,null,traffic.cars)
		check(car.pos.z>stop_z+.621,"back away from pedestrian")
		world.person=Vector3.INF
	world.wet=.0
	car.parked(start,.0)
	var barrier=StaticBody3D.new()
	var box=CollisionShape3D.new()
	box.shape=BoxShape3D.new()
	box.shape.size=Vector3(14.,3.,.13)
	barrier.add_child(box)
	barrier.position=start+Vector3.FORWARD*11.+Vector3.UP
	world.add_child(barrier)
	car.speed=25.
	for i in 24:
		car.drive(.05,.0,true,false,false,false,null,traffic.cars)
		check(car.pos.z>barrier.position.z+2.21,"thin roadside barrier")
	var halted=car.pos.z
	for i in 19:car.drive(.05,.0,false,true,false,false,null,traffic.cars)
	check(car.pos.z>halted+.711,"reverse from wall")
	barrier.free()

func countryside():
	traffic.restore({})
	traffic._country()
	var seen={}
	for code in traffic.country.resource.get_meta("lines",PackedInt32Array([101,102,103,104])):
		var route=traffic.country.service(code)
		var stops=route.main.stops
		for j in stops.size():
			var stop=stops[j]
			var p=stop.p-stop.f*1.163
			world.player.position=Vector3(p.x,stop.height+.197,p.y)
			tick(2)
			check(traffic.view.halts.has(stop.key),"regional shelter")
			var pick=traffic._rural_stop()
			check(pick and pick.service.main.line==code,"stop identity "+stop.name)
			check(traffic.prompt().contains(stop.name),"regional prompt "+stop.name)
			check(traffic.interact(),"rural boarding "+stop.name)
			if not traffic.active:continue
			check(not traffic.driving and traffic.ride.corridor==code,"rural route")
			tick(3)
			var v=traffic.ride
			if stop.site>=0:seen[stop.site]=true
			check(v.door>.79 and v.speed==.0,"coach doors")
			check(traffic.view.rigs[v.serial].root.scale.z<.92,"short-wheelbase coach")
			check(v.p.distance_to(stop.p)<6.12,"stop alignment")
			if j==1:
				var data=traffic.state()
				traffic.stop()
				traffic.restore(data)
				tick()
				check(traffic.active and traffic.ride.corridor==code,"restore coach")
				traffic.key(KEY_SPACE)
				traffic.key(KEY_V)
				tick(2)
				traffic.key(KEY_D)
			var target=traffic.selected if traffic.selected>=0 else traffic._next(traffic.ride.station)
			traffic.key(KEY_R)
			tick()
			check(not traffic.active,"rural alighting")
			var here=Vector2(world.player.position.x,world.player.position.z)
			check(here.distance_to(stops[target].p)<5.731,"regional fast stop")
			check(traffic._rural_stop()!=null,"re-board after alighting")
	check(seen.size()==preload("res://scripts/east29_sites.gd").TOWNS.size()-6+3,"all country sites and airports")
	var start=traffic.country.service(101).main.stops[0]
	world.player.position=Vector3(start.p.x,start.height+.17,start.p.y)
	tick(2)
	check(traffic.interact(),"coach trip")
	tick(79,.093)
	check(traffic.active and traffic.ride.speed>.0,"regional departure")
	if not traffic.active:return
	var save=traffic.state()
	traffic.restore(save)
	tick()
	check(traffic.ride.corridor==101 and absf(traffic.ride.s-save.bus.s)<2.,"moving coach restore")
	traffic.key(KEY_E)
	for j in 1200:
		if not traffic.active:break
		tick(1,.128)
	check(not traffic.active,"real-time intercity stop")
	traffic.stop()

func run():
	root.add_child(world)
	traffic=Traffic.new(world)
	tick()
	check(not traffic.flow and not traffic.view,"lazy init")
	bus_checks()
	car_checks()
	avoidance()
	countryside()
	traffic.stop()
	world.player.position=Vector3.ZERO
	tick()
	check(traffic.view.rigs.is_empty(),"unload")
	print("Traffic runtime ",count," checks, ",fail," failures, ",world.saved," saves")
	world.free()
	traffic=null
	quit(0 if not fail else 1)
