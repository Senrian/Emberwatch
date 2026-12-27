extends "res://tools/east29_traffic_runtime_test.gd"
# A driver meets a walker at the same point of the road. Exercise the
# physical steering, traction, safety brake, and getting out of the car.
class Water:
	var start=INF
	func wet_level(q):return Plan.BASE+.94 if q.z>start else -8.

class Town:
	var life={"actors":{}}
	func move(p,end,role="cross"):
		life.actors[0]={"row":{"role":role,"a":p,"b":end,"control":1},
			"node":{"position":p},"to_b":true,"wait":.0,"pace":1.692,
			"walking":role=="cross","has_crossed":role=="cross"}
	func clear():life.actors.clear()
	func people_near(p,r):
		for actor in life.actors.values():
			if p.distance_squared_to(actor.node.position)<r*r:return true
		return false

var town=Town.new()
var car
var attempts=0
var closest=INF

func travel(dt,back=false):
	world.clock_s+=dt
	car.drive(dt,.0,not back,back,false,true,null,traffic.cars)

func walk(wet,speed,dt,way):
	attempts+=1
	var hit=Plan.node(0,0)+Vector3(-10.11,.0,5.25)
	var ahead=Vector3.RIGHT
	var side=Vector3.BACK*way
	world.wet=wet
	car.parked(hit-ahead*(2.592*speed+car.half),-PI*.5)
	car.speed=speed
	var gap=INF
	var brake=false
	for k in ceili(7.71/dt):
		var person=hit+side*(1.692*(k*dt-2.592))
		town.move(person,hit+side*13.)
		travel(dt)
		if car.tour.yielding>.0:brake=true
		var offset=Vector2(person.x,person.z)-car.p
		var margin=maxf(absf(offset.dot(car.f))-car.half,absf(offset.cross(car.f))-car.width)
		gap=minf(gap,margin)
		check(car.impact<=.0,"no impact metal sound")
	check(gap>.276,"yielding clearance "+str(gap))
	check(brake and car.pos.x>hit.x+5.,"braking and continuing")
	closest=minf(closest,gap)

func reverse_test():
	var start=Vector3(9114,2.5,1360.)
	for sign0 in [-1.,1.]:
		car.parked(start,-PI*.5)
		var p=start+Vector3.RIGHT*sign0*9.434
		town.move(p,p,"gate")
		for k in 75:travel(.047,sign0<.0)
		check(absf(car.speed)<.078 and car.pos.distance_to(p)>car.half+.4,"village brake "+str(sign0))
		var before=car.pos.distance_to(p)
		for k in 15:travel(.047,sign0>.0)
		check(car.pos.distance_to(p)>before+.62,"escape")
		car.parked(start,-PI*.5)
		town.move(p+Vector3.UP*10.,p,"gate")
		for k in 68:travel(.047,sign0<.0)
		check((car.pos.x-p.x)*sign0>.49,"separate levels")

func exits():
	var start=Plan.node(0,0)+Vector3(24.,.0,5.25)
	car.parked(start,-PI*.5)
	town.clear()
	var first=car.dismount(traffic)
	check(first!=null,"open driver side")
	town.move(first,first,"gate")
	var alt=car.dismount(traffic)
	check(alt!=null and alt.distance_to(first)>1.44,"person at door")
	var other=traffic.cars[1]
	other.parked(alt,car.yaw)
	var rear=car.dismount(traffic)
	check(rear!=null and rear.distance_to(first)>1.44 and rear.distance_to(alt)>1.44,"other car at door")
	other.reset()
	town.clear()
	var curb=Plan.node(0,0)+Vector3(24.,.0,5.91)
	car.parked(curb,-PI*.5)
	var outside=car.dismount(traffic)
	check(outside!=null and Plan.closest(outside)>.3,"prefer pavement")
	var wet=Water.new()
	wet.start=curb.z+.1
	car.rivers=wet
	var dry=car.dismount(traffic)
	check(dry!=null and dry.z<curb.z,"avoid flooded pavement")
	wet.start=-INF
	check(car.dismount(traffic)==null,"stay in car when all exits underwater")
	car.rivers=null

func run():
	root.add_child(world)
	traffic=Traffic.new(world)
	car=traffic.cars[0]
	car.community=town
	for wet in [.0,.91]:
		for speed in [8.1,22.,37.5]:
			for dt in [.017,.047,.122]:
				for side in [-1.,1.]:walk(wet,speed,dt,side)
	reverse_test()
	exits()
	print("Yield ",attempts," crossing approaches, ",count," checks ",fail," errors, closest margin ",closest)
	world.free()
	car=null
	traffic=null
	quit(1 if fail else 0)
