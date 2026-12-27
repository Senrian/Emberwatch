extends SceneTree
const Traffic=preload("res://scripts/east29_traffic.gd")
const Mock=preload("res://tools/east29_traffic_runtime_test.gd").Mock
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Kit=preload("res://scripts/kit.gd")

class Relay:
	extends RefCounted
	const LEADS=["ethan","hannah","ryan","mei","carlos","noah"]
	var tailor=preload("res://scripts/relay_tailor.gd").new()

var world=Mock.new()
var traffic
var count=0
var errors=0

func check(flag,text):
	count+=1
	if flag:return
	if errors<9:print("FAIL ",text)
	errors+=1

func _initialize():run.call_deferred()

func clearance():
	var scene=traffic.view
	var passage=scene.passage
	for code in [1]+Array(traffic.country.resource.get_meta("lines",PackedInt32Array([101,102,103,104]))):
		var city=code==1
		var route=Flow.new().main if city else traffic.country.service(code).main
		var v=Flow.Vehicle.new()
		v.path=route
		v.corridor=0 if city else code
		v.axle=5.4
		for i in route.platforms.size():
			v.station=i
			var frame=passage._forecourt(v)
			var mark
			if city:
				if not scene.stations.has(i):scene._station(i)
				mark=scene.stations[i]
			else:
				var stop=route.stops[i]
				if not scene.halts.has(stop.key):
					scene._halt({"service":traffic.country.service(code),"stop":stop,"id":i})
				mark=scene.halts[stop.key]
			var transform=mark.transform.affine_inverse()*frame
			var signs=0
			for child in mark.get_children():
				if not city and child is Label3D and child.text==route.names[i]:signs+=1
				if not child is CollisionShape3D or child.position.y>2.:continue
				var edge=child.shape.size*.5
				for k in 68:
					for path in [passage.ABOARD,passage.EXIT]:
						var p=transform*passage.at(path,.1*k)-child.position
						var d=Vector2(maxf(absf(p.x)-edge.x,.0),maxf(absf(p.z)-edge.z,.0))
						check(d.length()>.32,"platform %s station %d clearance %.2f"%[code,i,d.length()])
			if not city:check(signs==2,"two station faces")

func run():
	root.add_child(world)
	world.places.k=Kit.new(world)
	world.relay=Relay.new()
	traffic=Traffic.new(world)
	traffic._country()
	var lines=[1,101,104]
	if traffic.country.resource.has_meta("line_107"):lines.append_array([105,106,107])
	for route in lines:
		traffic.restore({})
		var i=0
		var at=Stops.POINTS[0]
		if route!=1:
			traffic._country()
			i=2
			at=traffic.country.service(route).main.stops[i].p
		world.player.position=Vector3(at.x,2.66,at.y)
		traffic.step(.035)
		check(traffic.interact(),"boarding")
		check(traffic.active,"riding")
		if not traffic.active:continue
		var v=traffic.ride
		var passage=traffic.view.passage
		check(passage and passage.actors.size()==2,"animated passenger pair")
		var previous=[]
		for j in 244:
			world.clock_s+=.035
			traffic.step(.035)
			var rig=traffic.view.rigs[v.serial]
			for k in 2:
				var a=passage.actors[k]
				var p=a.node.position
				check(p.is_finite(),"finite passenger")
				if j==0:previous.append(p)
				check(p.distance_to(previous[k])<.64,"continuous walk")
				previous[k]=p
				var local=rig.root.to_local(p)
				if v.wait>.0 and absf(local.x-1.25)<.103:
					var door=-3.914 if k==i%2 else .978
					check(absf(local.z-door)<.177 and v.door>.962,"uses correct opening")
				check(a.anim.has_animation("route/Walk"),"skeleton clip")
				a.anim.advance(.035)
		check(v.wait==.0 and v.speed>.0,"departed")
		var rider=passage.actors[i%2].node
		var local=traffic.view.rigs[v.serial].root.to_local(rider.position)
		check(absf(local.x-.234)<.021 and absf(local.y-.353)<.021,"on board")
		traffic.stop()
	clearance()
	traffic.view.clear()
	check(not traffic.view.passage.actors[0].node.visible,"clear")
	print("Passage ",count," checks ",errors," errors")
	world.free()
	traffic=null
	quit(1 if errors else 0)
