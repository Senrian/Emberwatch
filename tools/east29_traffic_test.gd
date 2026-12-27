extends SceneTree
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const Plan=preload("res://scripts/east29_plan.gd")
var failures=0
var checked=0

func test(value,msg):
	checked+=1
	if value:return
	if failures<18:print("FAIL ",msg)
	failures+=1

func _initialize():
	var t=Time.get_ticks_usec()
	var world=Flow.new()
	print("Routes ",world.paths.size()," vehicles ",world.fleet.size()," init ",(Time.get_ticks_usec()-t)*.001,"ms")
	for path in world.paths:
		test(path.points.size()==path.angles.size() and path.curve.size()==path.points.size(),"continuity")
		test(path.points[0].distance_to(path.points[-1])<.01,"closed arc")
		print("path ",path.length," signals ",path.signals.size()," markers ",path.crossings.size())
		var last=-1.
		var shoulder=-INF
		for i in path.points.size():
			test(path.distances[i]>last,"sorted distance")
			last=path.distances[i]
			var p=path.points[i]
			var q=Plan.closest(Vector3(p.x,2.5,p.y))
			shoulder=maxf(shoulder,q)
		print(" worst edge clearance ",-shoulder)
		test(shoulder<-.621,"no clipped corners")
	for i in Stops.POINTS.size():
		var at=world.main.sample(world.main.platforms[i])
		var d=Vector2.from_angle(at.z)
		var q=Vector2(at.x,at.y)+d*3.914+Vector2(-d.y,d.x)*3.35
		test(d.dot(Stops.direction(i))>.9999 and q.distance_to(Stops.POINTS[i])<.042,"front door alignment "+str(i))
		test(world.main.next_station(world.main.platforms[i]-.24)==i,"next stop")
		test(world.main.next_station(world.main.platforms[i]+.24)==Stops.next(i),"leave stop")
	test(world.main.signals.size()==8,"both corners and crossings")
	var clock=.0
	var boardings=0
	var brakes=0
	var door_still=true
	var yielding=false
	var loops=0
	var overshoot=0
	var cpu=0
	var mini=INF
	var allotted=260 if "--long" in OS.get_cmdline_user_args() else 24
	var last_stop=-1
	for tick in allotted*20:
		clock+=.05
		var before=Time.get_ticks_usec()
		world.update(.05,clock,Stops.POINTS[0])
		cpu+=Time.get_ticks_usec()-before
		for v in world.buses:
			if v.door>.20 and v.speed>.001:door_still=false
			if v.door>.96:boardings+=1
			if v.brake:brakes+=1
			if v.yield_to>.0:yielding=true
			if v.following>=0:
				mini=minf(mini,fposmod(world.fleet[v.following].s-v.s,v.path.length))
			if v==world.buses[0] and v.wait>1. and v.station!=last_stop:
				last_stop=v.station
				loops+=1
		if tick%7==0:
			for v in world.fleet:
				if not v.p.is_finite() or v.speed<0. or v.speed>21.:overshoot+=1
	test(door_still and boardings>0 and brakes>0,"station dwell")
	test(mini>12.4,"headway")
	test(overshoot==0,"finite motion")
	for i in Stops.POINTS.size():
		var coach=world.wait_for(i)
		test(world.at_stop(i)==coach,"wait")
		test(Stops.nearest(coach.p)==i,"stop identity")
	print("Simulation ",allotted,"s, avg ",cpu/(allotted*20)," us; board frames ",boardings," yielding ",yielding," headway min ",mini," first bus calls ",loops)
	print("TRAFFIC ",checked," checks ",failures," failures")
	quit(1 if failures else 0)
