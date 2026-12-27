extends SceneTree
const Route=preload("res://scripts/east29_traffic_route.gd")
const Sites=preload("res://scripts/east29_sites.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Flow=preload("res://scripts/east29_traffic_flow.gd")
var checks=0
var failures=0

func check(good,what):
	checks+=1
	if good:return
	failures+=1
	if failures<12:print("FAIL ",what)

func _initialize():
	var staged="--staged" in OS.get_cmdline_user_args()
	var base=OS.get_environment("EMBER_VIADUCT_TEST")+"/" if staged else "res://assets/east29_traffic/"
	var route=Route.new(load(base+"itinerary.res"))
	var world=JSON.parse_string(FileAccess.get_file_as_string("res://assets/east29/roads.trail"))
	check(route.network.get_meta("trail_length")==FileAccess.get_file_as_bytes("res://assets/east29/roads.trail").size(),"rebake network after survey change")
	var forecourts=route.network.get_meta("forecourts",PackedVector2Array())
	for j in Sites.TOWNS.size():
		var id=Sites.FIRST+j
		check(j<forecourts.size() and forecourts[j]==Sites.pos(id),"rebake network after relocation of %d"%id)
	for road in world.roads:
		var coords=route.road(road.id)
		check(coords.size()>=road.points.size()*.96,"preserve roads")
	for j in world.bridges.size():
		var bridge=world.bridges[j]
		var line=route.road("span%d"%j)
		check(line[0].distance_to(Vector2(bridge[0],bridge[1]))<.1,"span departure")
		check(line[-1].distance_to(Vector2(bridge[2],bridge[3]))<.1,"span arrival")
	var car=Flow.Vehicle.new()
	var peak=0
	var reroutes=0
	var started=Time.get_ticks_usec()
	var ids=range(Sites.FIRST,Sites.FIRST+Sites.TOWNS.size())+[141,142,143]
	var between=0
	for target in ids:
		for first in ids:
			if first==target:continue
			var start=route.destination(first)
			var line=route.path(start,target)
			if (start.x<0)!=(route.destination(target).x<0):
				check(line.is_empty(),"no route over water")
				car.p=start
				route.update(.4,car,target)
				check(route.disconnected and not route.on_road,"cross-water indication")
				between+=1
				continue
			check(not line.is_empty(),"route found")
			check(line[0].distance_to(start)<24. and line[-1].distance_to(route.destination(target))<24.,"public forecourts %d -> %d"%[first,target])
			var span=.0
			for i in line.size()-1:
				var d=line[i].distance_to(line[i+1])
				check(d<18. and d>.1,"continuous")
				span+=d
			for i in range(0,line.size()-1,77):
				car.p=line[i]
				car.f=line[i].direction_to(line[i+1])
				car.heading=car.f.angle()
				var before=Time.get_ticks_usec()
				route.update(.31,car,target)
				peak=maxi(peak,Time.get_ticks_usec()-before)
				reroutes+=1
				check(route.on_road and route.remaining>=.0 and not route.hint().is_empty(),"dashboard")
				if i==0:check(absf(route.remaining-span)<24.,"distance")
			car.p=route.destination(target)
			route.update(.4,car,target)
			check(route.hint()=="靠边停车","arrival")
	var elapsed=Time.get_ticks_usec()-started
	print("All ",ids.size()*(ids.size()-1)," pairs including ",between," crossings, ",reroutes," updates, max ",peak," us, total ",elapsed*.001," ms")
	print(checks," checks ",failures," failures")
	quit(1 if failures else 0)
