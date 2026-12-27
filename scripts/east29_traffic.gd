extends RefCounted
# Real-time city service, passenger seats and private cars. The road network
# is allocated on the first visit, never on a new northern save.
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const Cab=preload("res://scripts/east29_traffic_cab.gd")
const Car=preload("res://scripts/east29_traffic_car.gd")
const Country=preload("res://scripts/east29_traffic_country.gd")
const Scale=preload("res://scripts/east29_traffic_service.gd").SCALE
const View=preload("res://scripts/east29_traffic_view.gd")
const SEATS=[Vector3(.882,1.557,-1.011),Vector3(-.878,1.568,-.246),Vector3(-.227,2.041,-2.451),Vector3(.451,1.871,4.206)]
const VIEWS=[-1.089,1.192,-.052,-.233]
const SEAT_NAMES=["右侧靠窗","左侧靠窗","前门扶手","后排座位"]
const UP=Vector3.UP
const FWD=Vector3.FORWARD
const DARK=Color("06191ee9")
const BOARD_WIDTH=5.96
var w
var g
var active=false
var paused=false
var flow
var approaching
var country
var near=[]
var view
var cars=[]
var ride=null
var taxi
var driving=false
var cabin=true
var seat=0
var selected=-1
var origin=-1
var pickup=-1
var look=.0
var pitch=.0
var glance=.0
var idle=.0
var hint=.0
var dim=.0
var query=PhysicsRayQueryParameters3D.new()
var boarding=preload("res://scripts/east29_traffic_boarding.gd").new()

func _init(world):
	w=world
	g=w.g
	for j in Car.START.size():cars.append(Car.new(w,j))
	query.exclude=[g.player.get_rid()]
	query.collision_mask=1

func _network():
	if flow:return
	if approaching:
		while not approaching.prepare():pass
		flow=approaching
		approaching=null
	else:
		if view and view.pending.has("streets"):view._bundle("streets",true)
		flow=Flow.new()
	flow.cars=cars
	if w.get("east") and w.east.has_method("people_near"):
		flow.community=w.east
		for car in cars:
			car.community=w.east

func _country():
	if not country:country=Country.new(w,cars)

func _corridor_zone(p):
	if Plan.here(p.x,p.z):return true
	if p.x>4090. and p.z< -788.:return true
	return p.x>3056. and p.x<4330. and p.z< -684. and p.z> -2592.

func _rural_stop():
	var p=g.player.position
	var at=Vector2(p.x,p.z)
	if not _corridor_zone(p) or Plan.blocks(at,-28.):return null
	_country()
	country.activate(at)
	return country.platform(p)

func _names():
	return ride.path.names if ride.corridor else Stops.NAMES

func _line():
	return ("%d 路  %s"%[ride.corridor,ride.path.title]) if ride.corridor else "1 路  城区环线"

func _next(id):
	return Stops.neighbour(_names(),id)

func _scene():
	if not view:
		view=View.new(w)
		view.set_paused(paused)

func state():
	var data={"cars":[]}
	for vehicle in cars:data.cars.append(vehicle.state())
	if active:
		data.cabin=cabin
		if taxi:data.taxi=taxi.state()
		elif driving:data.driver=ride.index
		else:
			data.bus={"line":ride.corridor,"serial":ride.serial,"s":ride.s,"wait":ride.wait,"station":ride.station,
				"speed":ride.speed,"stop":selected,"origin":origin,"seat":seat,"stages":_names().size()}
	return data

func restore(data):
	stop()
	if not data is Dictionary:data={}
	var parked=data.get("cars",[])
	for car in cars:
		if parked is Array and parked.size()>car.index:car.restore(parked[car.index])
		else:car.reset()
	flow=null
	approaching=null
	country=null
	near.clear()
	if view:view.clear()
	if w.riding():return
	if data.has("taxi"):
		var saved_taxi=Cab.new()
		if saved_taxi.read(data.taxi):
			taxi=saved_taxi
			taxi.begin(self,taxi.origin,true)
			cabin=data.get("cabin",true) if taxi.phase==Cab.RIDE else true
			if not cabin:taxi._recenter(self)
			return
	var id=data.get("driver",-1)
	if id is int and id>=0 and id<cars.size():
		_enter(cars[id],data.get("cabin",false),true)
		return
	var saved=data.get("bus",{})
	if not saved is Dictionary or not saved.has("s"):return
	var s=saved.s
	if not (s is float or s is int) or not is_finite(s):return
	var route
	var line=int(saved.get("line",0))
	var count=Stops.NAMES.size()
	if line>=101:
		_country()
		if not country.resource.has_meta("line_%d"%line):return
		var run=country.service(line)
		route=run.restore_phase(s,int(saved.get("serial",run.first)))
		saved=run.migrate(saved,route)
		count=run.main.names.size()
	else:
		_network()
		route=flow.buses[posmod(int(saved.get("serial",0)),flow.buses.size())]
		var shift=flow.main.chainage(saved)-route.s
		for v in flow.buses:flow.locate(v,v.s+shift)
	route.wait=clampf(saved.get("wait",0.),.0,Flow.HOLD)
	route.speed=clampf(saved.get("speed",.0),.0,route.limit)
	route.station=posmod(int(saved.get("station",route.station)),count)
	if route.wait>.0:
		route.speed=.0
		route.door=smoothstep(.0,Flow.OPEN,minf(Flow.HOLD-route.wait,route.wait))
	seat=posmod(int(saved.get("seat",0)),SEATS.size())
	selected=clampi(saved.get("stop",-1),-1,count-1)
	origin=clampi(saved.get("origin",route.station),0,count-1)
	_enter(route,data.get("cabin",true),true)

func set_paused(value):
	paused=value
	if view:view.set_paused(value)

func nearby():
	var p=g.player.position
	var at=Vector2(p.x,p.z)
	for car in cars:
		if absf(car.pos.y-p.y)>1.872:continue
		var d=at-car.p
		if absf(d.cross(car.f))<=2.791 and absf(d.dot(car.f))<=3.31 and d.length_squared()<11.4:
			car.query.from=p+UP*1.102
			car.query.to=car.pos+UP*1.108
			var hit=g.get_world_3d().direct_space_state.intersect_ray(car.query)
			if hit.is_empty() or (hit.collider and hit.collider.get_meta("vehicle",0)==car.serial):return car
	return null

func platform():
	var p=g.player.position
	if absf(p.y-Plan.BASE)>1.667:return -1
	var at=Vector2(p.x,p.z)
	if not Plan.blocks(at):return -1
	var id=Stops.nearest(at)
	var f=Stops.direction(id)
	var delta=at-Stops.POINTS[id]
	if delta.dot(f)<-BOARD_WIDTH or delta.dot(f)>2.33:return -1
	if f.cross(delta)<-1.271 or f.cross(delta)>2.492:return -1
	return id

func prompt():
	if active or w.riding():return ""
	if boarding.bus and boarding.valid(self):return boarding.prompt()
	var car=nearby()
	if car:return "E  驾驶家用轿车    /    "+["金桂苑","澄湾广场","西屿机场"][car.index]
	var id=platform()
	if id<0:
		var pick=_rural_stop()
		if not pick:
			if Cab.stand(w)!=Cab.Rail.ORIGIN:return "E   路边招出租    /    选市内地点或城际车站方向"
			return ""
		var line=pick.service.main
		var next=line.names[Stops.neighbour(line.names,pick.id)]
		var waiting="上车" if pick.service.at_stop(pick.id) else "候车上车"
		return "E  %s   ·   Shift+E 看进站    /    %d 路 %s    %s → %s"%[waiting,line.line,line.title,pick.stop.name,next]
	var service="候车上车"
	if flow:
		if flow.at_stop(id):service="乘车"
		else:
			var bus=flow.soonest(id)
			var d=fposmod(flow.main.platforms[id]-bus.s,flow.main.length)
			service="候车上车  ·  车辆距站 %d 米"%ceili(d)
	return "E  %s   ·   Shift+E 看进站    /    1 路  %s  →  %s"%[service,Stops.NAMES[id],Stops.NAMES[Stops.next(id)]]

func interact():
	if active:return key(KEY_E)
	if w.riding():return false
	var car=nearby()
	if car:
		_enter(car,false)
		return true
	var id=platform()
	var run
	if id<0:
		var pick=_rural_stop()
		if not pick:
			var curb=Cab.stand(w)
			if curb==Cab.Rail.ORIGIN:return false
			taxi=Cab.new()
			taxi.begin(self,curb)
			return true
		id=pick.id
		run=pick.service
	else:
		_network()
		run=flow
	var bus=run.at_stop(id)
	var approach=g.down(KEY_SHIFT) and not boarding.bus
	if not bus and not boarding.clear(self,run,id,approach):return true
	if bus==null and approach:
		boarding.begin(self,run,id)
		return true
	if bus==null:
		bus=run.wait_for(id)
		dim=.302
	_board(bus,id)
	return true

func _board(bus,id):
	boarding.cancel()
	if bus.wait<1.83 and bus.wait>Flow.OPEN:
		bus.guest=maxf(bus.guest,1.83-bus.wait)
	origin=id
	seat=0
	selected=-1
	_enter(bus,true)

func _enter(v,interior,restoring=false):
	_scene()
	active=true
	ride=v
	driving=ride.serial<0
	if ride.corridor:
		country.scan=.0
		country.update(.0,ride.p,false,ride.corridor)
	cabin=interior
	pickup=-1 if driving or ride.wait<=.0 else ride.station
	w.binoculars=false
	w.in_water=false
	w.rivers.depth=.0
	w.wayhouse.cancel()
	g.player.velocity=Vector3.ZERO
	g.run=.0
	g.ads=false
	g.burst=0
	g.reload_time=.0
	g.arms.visible=false
	hint=6.
	_recentred()
	pose()
	view.board(ride)
	view.step(.0,flow,cars,ride,cabin,country)
	if not restoring:
		g.sound("load",-8,1.1 if driving else 1.29)
		if not driving:g.notice(_line()+"    /    "+_names()[origin]+" 上车    ·    "+_names()[_next(origin)]+" 下一站",2.7)

func _recentred():
	look=.0 if driving or not cabin else VIEWS[seat]
	pitch=(-.135 if driving else -.084) if cabin else -.233
	glance=.0
	idle=1.31

func stop():
	boarding.cancel()
	if not active:return
	var angle=ride.yaw if driving else atan2(-ride.f.x,-ride.f.y)
	if driving:ride.parked(ride.pos,ride.yaw)
	if view:view.unboard()
	if flow:flow.hired=null
	active=false
	driving=false
	ride=null
	taxi=null
	selected=-1
	origin=-1
	dim=.0
	g.arms.visible=true
	g.cam.fov=69.
	g.pitch=-.163
	g.yaw=angle
	g.player.velocity=Vector3.ZERO
	g.update_cam()

func _exit():
	var at
	var station=-1
	var arrival=""
	if driving:
		if absf(ride.speed)>.777:
			g.notice("按住空格停稳，再按 E 下车")
			return
		at=ride.dismount(self)
		if at==null:
			g.notice("车门旁有来车或障碍，稍微挪动后再下车")
			return
	else:
		if ride.wait<=.0:
			_choose(Stops.ahead(_names(),ride.station,false))
			return
		if ride.door<.69:
			# A request at either end of the door cycle refers to this
			# platform. Mirror the timer so reopening has no visual jump.
			if ride.wait<Flow.OPEN:
				ride.wait=Flow.HOLD-ride.wait
				ride.guest=.0
				ride.lights=1
			selected=ride.station
			g.notice(_names()[selected]+"    /    正在开门，稍后自动下车",1.1)
			return
		station=ride.station
		arrival=_line()+"    /    "+_names()[station]+" 到站"
		var transfer=Stops.directions(ride.corridor,_names()[station])
		if transfer!="":arrival+="    ·    "+transfer
		at=boarding.point(self,ride)
		if at==null:
			ride.guest=maxf(ride.guest,1.71)
			selected=-1
			if boarding.holdoff<=.0:
				g.notice("站台暂时拥挤，稍后再按 E 下车")
				boarding.holdoff=1.65
			return
		if ride.wait>Flow.OPEN:ride.guest=maxf(ride.guest,.517)
	g.player.position=at
	stop()
	if station>=0:
		g.yaw+=PI*.5
		g.update_cam()
		g.notice(arrival)
	g.sound("step",-6,.88)
	g.save()

func _choose(id):
	selected=posmod(id,_names().size())
	if view:view.chime()
	g.notice("已预约    /    "+_names()[selected]+" 下车    ·    R 快进到站",2.1)

func key(code):
	if not active:return interact() if code==KEY_E else false
	if taxi:return taxi.key(self,code)
	if code==KEY_E:
		if not driving and ride.wait<=.0 and selected==Stops.ahead(_names(),ride.station,false):
			selected=-1
			g.notice("已取消预约，继续乘坐")
		else:_exit()
		return true
	if code==KEY_V:
		cabin=not cabin
		_recentred()
		g.sound("click",-9)
		pose()
		return true
	if driving:
		if code==KEY_G:view.horn()
		else:ride.tour.key(ride,code)
	else:
		var next=Stops.ahead(_names(),ride.station,ride.wait>.0)
		if code==KEY_SPACE:
			cabin=true
			seat=posmod(seat+1,SEATS.size())
			_recentred()
			pose()
			g.sound("step",-10)
		if code==KEY_A or code==KEY_D:
			_choose(Stops.select_stop(_names(),ride.station,ride.wait>.0,selected,1 if code==KEY_D else -1))
		if code==KEY_R:
			var target=selected if selected>=0 else next
			var run=country.service(ride.corridor) if ride.corridor else flow
			if not boarding.clear(self,run,target):return true
			if ride.corridor:
				country.service(ride.corridor).resume_bus(target,ride.serial)
				country.scan=.0
				country.update(.0,ride.p,false,ride.corridor)
			else:
				flow.resume_bus(target,ride.serial)
				flow.scan=.0
			selected=-1
			pickup=target
			pose()
			view.step(.0,flow,cars,ride,cabin,country)
			view.chime()
			_exit()
			dim=.261
	return true

func motion(rel):
	if not active:return false
	var delta=-rel.x*.00212*g.sens
	if driving and not g.testing and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		glance=clampf(glance+delta,-2.82-look,2.82-look)
	elif driving:look=clampf(look+delta,-2.62,2.62)
	else:look=wrapf(look+delta,-PI,PI)
	pitch=clampf(pitch-rel.y*.00212*g.sens,-1.11,.819 if cabin else .341)
	idle=.94
	return true

func _drive(dt,local_flow):
	var free=not g.testing and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not free:glance=lerpf(glance,.0,1.-exp(-dt*10.2))
	idle-=dt
	var keyboard=float(g.down(KEY_A))-float(g.down(KEY_D))
	var follow=clampf(look*1.965,-1.,1.) if not free and ride.speed>=-.02 else .0
	var old_yaw=ride.yaw
	ride.drive(dt,keyboard+follow,g.down(KEY_W),g.down(KEY_S),g.down(KEY_SPACE),g.down(KEY_SHIFT),local_flow,cars)
	var angle=angle_difference(old_yaw,ride.yaw)
	if angle*follow>.0 and not free:
		look=move_toward(look,.0,absf(angle))
	if idle<.0 and not free and absf(ride.speed)>3.:
		if ride.speed<.0:look=move_toward(look,.0,dt*2.4)
		pitch=lerpf(pitch,-.109 if cabin else -.212,1.-exp(-dt*2.22))

func _passenger():
	if ride.wait>.0:
		if ride.station!=pickup:
			pickup=ride.station
			if view:view.chime()
			g.notice(_line()+"    /    "+_names()[pickup]+" 到站    ·    开门后按 E 下车",3.55)
		if ride.station==selected and ride.door>.93:_exit()
	else:pickup=-1

func pose():
	if not active:return
	if taxi:
		taxi.pose(self)
		return
	var at=ride.pos if driving else Vector3(ride.p.x,ride.elevation+.035,ride.p.y)
	var yaw=ride.yaw if driving else atan2(-ride.f.x,-ride.f.y)
	var bank=(ride.bank+ride.lean) if driving else ride.crossfall+sin(ride.turn)*.027
	var slope=ride.slope+ride.brake_pitch if driving else ride.grade
	var movement=clampf(absf(ride.speed)/17.,.0,1.)
	var bob=(.0017+.0021*movement)*sin(g.clock_s*21.)+(.276*ride.bounce if driving else .0)
	g.player.position=at+UP*.118
	g.yaw=yaw+look+glance
	g.pitch=pitch+slope*.816
	if cabin:
		var eye=Vector3(-.398,1.189,-.042) if driving else SEATS[seat]
		if ride.corridor:eye*=Scale
		var basis=Basis.from_euler(Vector3(slope,yaw,bank))
		g.cam.global_position=at+basis*eye+UP*(bob+(ride.heave if driving else .0))
		g.cam.global_rotation=Vector3(g.pitch,g.yaw,bank*.73)
		g.cam.fov=(82. if driving else 76.)+2.87*movement
		return
	var axis=Basis.from_euler(Vector3(g.pitch,g.yaw,.0))
	var anchor=at+UP*(1.118 if driving else 2.321)
	var target=anchor+axis.z*((6.18+movement*.75) if driving else 11.73)
	query.from=anchor
	query.to=target
	var hit=g.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var length=anchor.distance_to(hit.position)-.253
		target=anchor+axis.z*maxf(1.19,length)
	g.cam.global_position=target
	g.cam.global_rotation=Vector3(g.pitch,g.yaw,bank*.18)
	g.cam.fov=68.+6.*movement

func step(dt):
	if paused:return
	dim=maxf(.0,dim-dt)
	hint=maxf(.0,hint-dt)
	var p=g.player.position
	var focus=Vector2(p.x,p.z)
	var inside=Plan.blocks(focus,257.)
	# Start CPU decompression a block before the first possible vehicle.
	# No traffic meshes are instantiated until they enter the view radius.
	if not flow and Plan.blocks(focus,429.):
		_scene()
		if not inside and view.city_ready():
			if not approaching:approaching=Flow.new(true,true,view.resources.streets)
			approaching.prepare()
	if inside:
		_network()
		var obstacle=Flow.INACTIVE if active or absf(p.y-Plan.BASE)>3.3 else focus
		if taxi:flow.update(dt,g.clock_s,taxi.obstacle(),taxi.clearance(),focus)
		else:flow.update(dt,g.clock_s,obstacle,.0,focus)
	var rural=_corridor_zone(p) and not Plan.blocks(focus,-231.)
	if rural:
		_country()
		country.update(dt,focus,not active,ride.corridor if active else 0)
	elif country:country.release()
	var rural_seen=country and not country.active.is_empty()
	boarding.step(self,dt)
	if active:
		near.clear()
		if inside:near.append_array(flow.near)
		if rural_seen:near.append_array(country.near)
		if taxi:taxi.step(self,minf(dt,.187))
		elif driving:_drive(minf(dt,.134),self)
		else:_passenger()
		if active:pose()
	if not inside and not active and not rural_seen:
		var parked=false
		for car in cars:
			if car.pos.distance_squared_to(p)<220.*220.:
				parked=true
				break
		if not parked:
			if view:
				view.poll_assets()
				view.clear()
			return
	_scene()
	view.step(dt,flow if inside else null,cars,ride,cabin,country if rural_seen else null)

func draw(u):
	if dim>.0:u.box(0,0,1600,900,Color(.014,.036,.041,smoothstep(.0,.247,dim)))
	if not active:return
	if taxi:
		taxi.draw(self,u)
		return
	var kms=roundi(absf(ride.speed)*3.6)
	if driving:
		var tour=ride.tour
		var gear="R" if tour.reverse else ("D" if ride.speed>.08 else "P")
		var condition=tour.road(ride)
		var warning=ride.avoid>.0 or tour.flood>.0 or ride.impact>.0
		u.box(1194,31,371,112,DARK)
		u.txt("%s    %03d km/h"%[gear,kms],1213,67,22,u.WHITE)
		u.txt(condition+"    "+tour.mode(ride.beam),1543,64,18,u.AMBER if warning else u.GREEN,u.cn,2)
		if tour.service>.0:u.bar(1213,86,330,4,1.-tour.service/tour.DURATION,u.AMBER)
		else:u.bar(1213,86,330,4,absf(ride.speed)/37.5,u.RED if ride.brake else u.GREEN)
		u.txt(tour.hint(),1213,122,17,u.WHITE)
		var blink=tour.blink()
		if blink!=0:
			var lamp="双闪" if blink==2 else ("左转" if blink<0 else "右转")
			u.txt(lamp,1543,122,17,u.AMBER if sin(g.clock_s*7.921)>.02 else u.WHITE,u.cn,2)
		elif tour.care>.0 and tour.road_name.is_empty():u.txt("%.1f km"%(tour.total*.001),1543,122,16,u.WHITE,u.cn,2)
		if view and view.dashboard and view.dashboard.route.guiding():
			var nav=view.dashboard.route
			var hint_text=nav.hint()
			var remain=nav.format(nav.remaining) if nav.on_road else ""
			if nav.target==nav.PIN:remain="直距 "+nav.format(nav.remaining)
			u.box(1194,151,371,46,DARK)
			u.txt(hint_text,1213,182,18,u.AMBER)
			u.txt(remain,1543,182,17,u.WHITE,u.cn,2)
		var guidance=tour.approach(ride,g.clock_s)
		if guidance.x>=0.:
			var led=[u.RED,u.AMBER,u.GREEN][int(guidance.x)]
			var status=["红灯","黄灯","绿灯"][int(guidance.x)]
			var line=205 if view and view.dashboard and view.dashboard.route.guiding() else 151
			u.box(1194,line,371,46,DARK)
			u.draw_circle(Vector2(1221,line+23),8.,led)
			u.txt("%s  %02d 秒"%[status,int(guidance.z)],1242,line+30,18,led)
			u.txt("停车线  %d m"%roundi(guidance.y),1543,line+30,17,u.WHITE,u.cn,2)
		u.box(240,816,1120,52,DARK)
		u.txt("W S 行驶   鼠标或 A D 转向   右键环顾   Shift 加速   空格 制动   F 灯   L 远近光   X 双闪   G 鸣笛   V 视角   E 下车",800,850,18,u.WHITE,u.cn,1)
		return
	var docked=ride.wait>.0
	var next=ride.station
	var earlier=posmod(next-1,_names().size())
	var span=fposmod(ride.path.platforms[next]-ride.path.platforms[earlier],ride.path.length)
	var gap=.0 if docked else fposmod(ride.path.platforms[next]-ride.s,ride.path.length)
	var pct=1.-clampf(gap/span,.0,1.)
	var names=_names()
	var returning=not docked and names[next]==names[earlier]
	var handoff=Stops.directions(ride.corridor,names[next])
	var guide=handoff
	if guide=="":
		if returning:guide="同站调头    /    开往 "+names[_next(next)]
		elif docked:guide="下一站    /    "+names[_next(next)]
		elif hint>.0:guide="按 E 预约，到站开门后自动下车"
	u.box(1139,31,426,88 if guide=="" else 119,DARK)
	u.txt(_line()+"    /    "+(SEAT_NAMES[seat] if cabin else "外景"),1159,62,19,u.GREEN)
	u.txt("%d km/h"%kms,1545,62,18,u.WHITE,u.cn,2)
	var line="到站    " if docked else ("调头    " if returning else "下一站    ")
	u.txt(line+_names()[next],1159,95,20,u.WHITE)
	var wait_text="即将关门" if ride.wait<1.327 else ("开门中" if ride.door<.81 else "开门  %d 秒"%ceili(ride.wait+ride.guest-Flow.OPEN))
	u.txt(wait_text if docked else "%d 米"%ceili(gap),1545,95,18,u.AMBER,u.cn,2)
	if guide!="":u.txt(guide,1159,132,17,u.GREEN)
	var resting=docked or returning
	var panels=Stops.ribbon(names,next,resting)
	var spacing=minf(328.,948./maxi(1,panels.size()-1))
	var left=800.-spacing*(panels.size()-1)*.5
	var focus=0 if resting else 1
	u.box(266,747,1068,120,DARK)
	u.box(left,780,spacing*(panels.size()-1),3,Color("627c76"))
	if not resting:u.box(left,780,spacing*pct,3,u.GREEN)
	for j in panels.size():
		var id=panels[j]
		var x=left+j*spacing
		var tone=u.AMBER if id==selected else (u.GREEN if j==focus else (u.ASH if j>focus else Color("78918b")))
		u.draw_circle(Vector2(x,781),7 if j==focus else 5,tone)
		u.txt(names[id],x,813,16,tone,u.cn,1)
	if not resting:u.draw_circle(Vector2(left+spacing*pct,781),4,u.WHITE)
	var exit_tip="E 下车" if docked else "E 预约下一站"
	if selected>=0:
		exit_tip="预约下车  "+names[selected]
		if not docked and selected==Stops.ahead(names,next,false):exit_tip+="    E 取消"
	u.txt(exit_tip+"      A D 选站      R 快进到站      空格 换座      V 视角      鼠标 环顾",800,850,18,u.WHITE,u.cn,1)
