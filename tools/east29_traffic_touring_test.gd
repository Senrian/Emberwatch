extends "res://tools/east29_traffic_runtime_test.gd"

class Basin:
	extends RefCounted
	func wet_level(p):
		return minf(5.,(p.x-5100.)*.079+Plan.BASE)

func lighting():
	var old={"cars":[{"pos":Car.START[0]+Vector3.LEFT*4.,"beam":false},{"pos":Car.START[1]}]}
	traffic.restore(old)
	check(traffic.cars.size()==3 and not traffic.cars[0].beam,"legacy cars")
	var car=traffic.cars[2]
	check(car.pos.distance_to(Car.START[2])<.01 and car.tour.total==.0,"new car defaults")
	world.player.position=car.pos-Vector3.RIGHT.rotated(Vector3.UP,car.yaw)*1.679
	tick(2)
	check(traffic.nearby()==car,"west airport door")
	check(traffic.interact(),"third car")
	tick(2)
	var rig=traffic.view.rigs[car.serial]
	check(rig.beam.visible and rig.beam.spot_range==41.,"dipped")
	traffic.key(KEY_L)
	tick()
	check(rig.beam.spot_range>90.,"high")
	var cross=Flow.Vehicle.new()
	cross.f=Vector2.LEFT
	cross.p=car.p+Vector2(33.,2.)
	traffic.near=[cross]
	car.distance_available(traffic,traffic.cars,false)
	tick()
	check(car.tour.dip>1. and rig.beam.spot_range<50.,"auto dip")
	tick(41)
	check(rig.beam.spot_range>90.,"resume main")
	traffic.key(KEY_X)
	tick()
	check(rig.last_lights.z==2.,"hazard")
	traffic.key(KEY_X)
	world.keys=[KEY_S]
	tick(11)
	check(rig.reverse_beam.visible and rig.last_lights.w<.0 and car.speed<-.3,"reversing")
	world.keys=[KEY_SPACE]
	tick(14)
	check(not rig.reverse_beam.visible and car.speed==.0,"brake")
	car.tour.dust=1.
	traffic.key(KEY_R)
	tick(9)
	check(car.tour.service>.0 and car.tour.service<car.tour.DURATION,"service")
	world.keys=[KEY_W]
	tick()
	check(car.tour.service==.0 and car.tour.dust>.94,"immediate cancellation")
	world.keys=[KEY_SPACE]
	tick()
	traffic.key(KEY_R)
	tick(90)
	check(car.tour.care>17990. and car.tour.dust<.001,"service complete")
	world.keys=[KEY_A,KEY_W]
	tick(24)
	check(car.tour.lamp<0 and rig.last_lights.z<.0,"indicator")
	var saved=traffic.state()
	var meter=car.tour.total
	var expected=car.pos
	traffic.restore(saved)
	check(traffic.driving and traffic.ride==car and car.pos.distance_to(expected)<.035,"restore third driver")
	check(meter>.3 and car.tour.total==meter and car.tour.high and car.tour.care>17980.,"restore preferences")
	world.keys=[]
	tick(34)
	check(car.tour.lamp==0,"cancel indicator")
	traffic.key(KEY_E)
	tick()
	check(not traffic.active,"exit")
	car.restore({"tour":{"dirt":INF,"tuned":-1,"m":[]}})
	check(car.tour.care==.0 and car.tour.total==.0 and car.tour.dust==.0,"invalid save")

func physics():
	traffic.stop()
	world.player.position=Vector3.ZERO
	tick(2)
	var car=traffic.cars[0]
	var distances=[]
	for wet in [.0,1.]:
		car.parked(Vector3(5106.,Plan.BASE,-51.),.0)
		world.wet=wet
		car.speed=22.
		for j in 102:
			if car.speed<=.0:break
			car.drive(.04,.0,false,false,true,false,null,[])
		distances.append(-51.-car.pos.z)
	check(distances[1]>distances[0]*1.14,"wet braking")
	world.wet=.0
	car.rivers=Basin.new()
	car.parked(Vector3(5093.,Plan.BASE,-31.),-PI*.5)
	for j in 201:
		car.drive(.045,.0,true,false,false,true,null,[])
	check(car.tour.flood>.0 and car.tour.depth>.04 and car.speed==.0,"shallow, not deep")
	check(car.impact==.0 and car.pos.x<5103.2,"no deep crash")
	for j in 51:car.drive(.075,.0,false,true,false,false,null,[])
	check(car.pos.x<5092. and car.tour.flood<=.0 and car.tour.depth==.0,"reverse back to shore")

func run():
	root.add_child(world)
	traffic=Traffic.new(world)
	lighting()
	physics()
	# A short simulation can finish before the crew textures stream in.
	# Drain pending requests before SceneTree shutdown, never while driving.
	for key in traffic.view.pending.keys():traffic.view._bundle(key,true)
	if traffic.view.crew_pending:
		ResourceLoader.load_threaded_get(traffic.view.ASSETS+"crew.res")
		traffic.view.crew_pending=false
	print("Touring ",count," checks, ",fail," failures")
	world.free()
	traffic=null
	quit(0 if not fail else 1)
