extends "res://tools/east29_crops_stream_check.gd"
const LABELS={207:["金雕"],209:["白鹭"],212:["绿头鸭","苍鹭"],216:["金雕"],220:["普通燕鸥"],223:["普通燕鸥"]}

class Site extends Stage:
	var avians
	var rivers
	var cam=Camera3D.new()
	var fast=false
	var audio={}
	func setup():
		super()
		g=self
		add_child(cam)
		cam.current=true
		cam.fov=14.
		avians=preload("res://scripts/avian.gd").new(self)

func _initialize():
	verify_routes.call_deferred()

func verify_routes():
	var stage=Site.new()
	root.add_child(stage)
	stage.setup()
	var fields=Crops.new(stage)
	var canopy=Canopy.new(stage,fields)
	var family=fields.flights
	var costs=[]
	for id in canopy.views.sites:
		var site=canopy.views.sites[id]
		stage.player.position=site.at
		stage.cam.position=site.at+Vector3.UP*1.62
		for i in 28:canopy.step(.03)
		await physics_frame
		await physics_frame
		verify(family.active==id,"wake "+str(id))
		var space=stage.root.get_world_3d().direct_space_state
		var shade=[]
		var lowest=100.
		var count=0
		var at_rest=[]
		for k in 610:
			var dt=.065
			stage.avians.clock+=dt
			var tick=Time.get_ticks_usec()
			family.step(fields,stage.player.position,dt)
			costs.append(Time.get_ticks_usec()-tick)
			var targets=family.wings if family.school else family.birds.map(func(b):return b.spot)
			for i in targets.size():
				var p:Vector3=targets[i]
				var label=site.name+" "+str(i)
				verify(p.is_finite(),label+" position")
				var above=p.y-stage.height(p.x,p.z)
				lowest=minf(above,lowest)
				verify(above>.113,label+" over land "+str(p))
				if i<at_rest.size():
					var ray=PhysicsRayQueryParameters3D.create(at_rest[i],p)
					var event=space.intersect_ray(ray)
					verify(event.is_empty(),label+" path "+str(p))
					verify(p.distance_squared_to(at_rest[i])<3.81,label+" speed")
				if k%51==7:
					stage.cam.look_at(p)
					var target=fields.observed(stage.cam)
					verify(target in LABELS[id],label+" photographed "+target)
					verify(absf(stage.cam.position.distance_to(p)-fields.observed_distance)<.79,label+" focused")
					if target not in shade:shade.append(target)
					count+=1
			at_rest=targets.duplicate()
		if id==212:
			stage.avians.last_alarm=stage.avians.clock
			stage.avians.alarm_at=site.at
			for k in 188:
				family.step(fields,stage.player.position,.056)
				stage.avians.clock+=.056
			verify(not family.birds[0].rig.visible and not family.birds[1].rig.visible,"ducks flew")
		verify(shade.size()==LABELS[id].size(),"species "+str(id))
		print(site.name," ",shade,", ",count," shots, ",snappedf(lowest,.01)," m clearance")
		await process_frame
	stage.player.position=Vector3.ZERO
	canopy.step(.032)
	verify(not family.school and family.active<0 and family.birds.is_empty(),"release")
	canopy.stop()
	fields.stop()
	stage.free()
	costs.sort()
	print("Flight ticks ",costs.size()," p50/p95/p99 us ",costs[costs.size()/2]," ",costs[int(costs.size()*.95)]," ",costs[int(costs.size()*.99)])
	print("checks ",passed," ok, ",failed," failed")
	quit(1 if failed else 0)
