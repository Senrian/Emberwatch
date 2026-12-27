extends RefCounted
# E keeps the fast timetable jump. Shift+E lets the passenger watch the
# last metres of the approach. The request is transient, never saved.
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const UP=Vector3.UP
var bus
var run
var number=-1
var elapsed=.0
var start=Vector3.ZERO
var holdoff=.0

func cancel():
	bus=null
	run=null
	number=-1
	elapsed=.0

# Timetable jumps may shift every NPC car, but must never materialise
# the coach around one of the player's parked vehicles. Use the baked
# pose at the door, including road elevation on upper-level platforms.
func clear(t,run,id,approach=false):
	var vehicle=run.buses[0]
	var stop=run.main.platforms[id]
	var center:Vector2
	var f:Vector2
	var h=Plan.BASE
	if vehicle.corridor:
		var sample={"s":stop,"axle":vehicle.axle}
		run.main.sample(sample)
		center=sample.p
		f=sample.f
		h=run.main.stops[id].height
	else:
		var sample=run.main.sample(stop)
		center=Vector2(sample.x,sample.y)
		f=Vector2.from_angle(sample.z)
	var tail=(14.67 if vehicle.corridor else 16.06) if approach else .0
	for car in t.cars:
		var d=car.p-center
		if absf(car.pos.y-h)>2.48 or d.length_squared()>27.*27.:continue
		var a=absf(f.dot(car.f))
		var b=absf(f.cross(car.f))
		var span=vehicle.half+car.half*a+car.width*b+.143
		if d.dot(f)>span or d.dot(f)<-span-tail:continue
		if absf(d.cross(f))>vehicle.width+car.width*a+car.half*b+.182:continue
		t.g.notice("自家轿车停在公交靠站区，挪车或换一站后再试",3.1)
		cancel()
		return false
	return true

func begin(t,service,id):
	run=service
	number=id
	elapsed=.0
	start=t.g.player.position
	bus=run.at_stop(id,false)
	if bus and bus.wait>Flow.OPEN:return
	if not bus:bus=run.soonest(id)
	var d=fposmod(run.main.platforms[id]-bus.s,run.main.length)
	if d>19. or bus.station!=id or bus.wait>.0 and bus.wait<=Flow.OPEN:
		var radius=14.67 if bus.corridor else 16.06
		var target=run.main.platforms[id]-radius
		if bus.corridor:
			run.shift(bus,target)
			t.country.scan=.0
		else:
			var shift=target-bus.s
			for vehicle in run.buses:
				run.locate(vehicle,vehicle.s+shift)
				vehicle.evaluated=run.elapsed
				vehicle.speed=7.64
			run.scan=.0
		bus.speed=minf(8.34,bus.ceiling)
		bus.station=id
		bus.lights=1
		t.dim=.392
	t.g.sound("click",-9)
	t.g.notice("已招手    /    等候前门打开    ·    E 快速上车    ·    走开取消",2.73)

func valid(t):
	if not bus or t.active or t.w.riding():return false
	if t.g.player.position.distance_squared_to(start)>3.482*3.482:return false
	if absf(t.g.player.position.y-start.y)>1.856:return false
	if t.g.get("page") and t.g.page!="":return false
	if not bus.corridor:return t.platform()==number
	if not t.country:return false
	var mark=t.country.platform(t.g.player.position)
	return mark!=null and mark.service==run and mark.id==number

func prompt():
	var gap=fposmod(run.main.platforms[number]-bus.s,run.main.length)
	var name=run.main.names[number] if bus.corridor else Stops.NAMES[number]
	var action="前门开启中" if bus.wait>.0 else ("车辆让行" if bus.speed<.064 else "进站  %d 米"%ceili(gap))
	return "%d 路   %s    /    %s   ·   E 快速上车   ·   走开取消"%[bus.corridor if bus.corridor else 1,name,action]

func step(t,dt):
	holdoff=maxf(.0,holdoff-dt)
	if not bus:return
	if not valid(t):
		cancel()
		return
	elapsed+=dt
	if bus.wait>Flow.OPEN and bus.door>.938 and absf(bus.speed)<.001:
		t._board(bus,number)
	elif elapsed>10.:
		t.g.notice("车辆暂时无法靠站，按 E 可直接候车上车")
		cancel()

# The boarding queue and the passenger leaving through the centre doors
# have separate walking paths. Probe a set of alternatives just inside
# the curb. Never resolve a collision by teleporting across a road.
func point(t,ride):
	var rural=ride.corridor>0
	var id=ride.station
	var f=ride.path.stops[id].f if rural else Stops.direction(id)
	var post=ride.path.stops[id].p if rural else Stops.POINTS[id]
	var side=Vector2(-f.y,f.x)
	var offsets=[3.282,4.118,5.214,-1.314,2.56,1.01,-1.967,5.436] if rural else [3.32,4.892,5.407,-1.179,2.226,.826,-1.947,1.328]
	var curb=[-.514,-.317,.142,.764] if rural else [-.847,-.592,-.184,.053]
	var area=t.g.get_world_3d().direct_space_state
	for across in curb:
		for along in offsets:
			var p=post-f*along+side*across
			var h=t.country.ground(p) if rural else Plan.BASE
			if absf(h-ride.elevation)>1.39:continue
			var at=Vector3(p.x,h+.213,p.y)
			if t.w.get("east") and t.w.east.has_method("people_near") and t.w.east.people_near(at,.811):continue
			if t.w.get("east") and t.w.east.get("props") and t.w.east.props.contains(at,.473):continue
			if not _free(t,p,h):continue
			t.query.from=at+UP*.112
			t.query.to=at+UP*1.562
			if not area.intersect_ray(t.query).is_empty():continue
			var clear=true
			for line in [f,side]:
				var extent=Vector3(line.x,.0,line.y)*.417
				t.query.from=at+UP*.446-extent
				t.query.to=at+UP*.446+extent
				if not area.intersect_ray(t.query).is_empty():
					clear=false
					break
			if clear:return at
	return null

func _free(t,p,h):
	for agents in [t.cars,t.flow.near if t.flow else [],t.country.near if t.country else []]:
		for v in agents:
			if v==t.ride:continue
			if absf(h-(v.pos.y if v.serial<0 else v.elevation))>2.6:continue
			var d=p-v.p
			if d.length_squared()>193.:continue
			if absf(d.cross(v.f))>v.width+.574:continue
			var dist=d.dot(v.f)
			if dist> -v.half-.541 and dist<v.half+.576+v.speed*.391:return false
	if t.view and t.view.passage:
		for actor in t.view.passage.actors:
			var node=actor.node
			if node.visible and absf(node.position.y-h)<1.16 and p.distance_squared_to(Vector2(node.position.x,node.position.z))<.692*.692:return false
	return true
