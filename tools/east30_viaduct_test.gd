extends SceneTree
# Cross-check all three DEMs, the live vehicle samplers and the same
# ConcavePolygonShape3D used in the game. Run with -- --drive to substep
# the real rider and sedan movement code in both directions.
const Bridge=preload("res://scripts/east30_viaduct.gd")
const Car=preload("res://scripts/east29_traffic_car.gd")
const Bike=preload("res://scripts/trailbike.gd")
const UP=Vector3.UP

class Reach:
	extends RefCounted
	const BRIDGE=Vector3(0.,-100.,.0)
	const YAW=.0
	func wet_level(_p):return -8.
	func standing_on_bridge(_p):return false

class East:
	extends RefCounted
	const STRIDE=3585
	const SCALE=4.
	var data
	var viaduct
	var marches
	var ibera
	func deck(p,ground):
		if ibera and p.x<.0 and p.z>4096.:return ibera.deck(p,ground)
		return viaduct.deck(p,marches.deck(p,ground) if marches else ground)
	func trail(_x,_z):return 26.

class World:
	extends Node3D
	var root=self
	var g=self
	var world=self
	var land=self
	var player=CharacterBody3D.new()
	var geo=StaticBody3D.new()
	var rivers=Reach.new()
	var westalpine=Reach.new()
	var weather={"wet":.42}
	var east=East.new()
	var north:PackedFloat32Array
	var alps:PackedFloat32Array
	var ground
	var night=.81
	var bridge
	func apron(_x,_z):return false
	func setup():
		add_child(player)
		add_child(geo)
		var f=FileAccess.open("res://assets/highroad/cordillera.land",FileAccess.READ)
		north=f.get_buffer(2049*2049*4).to_float32_array()
		f.close()
		f=FileAccess.open("res://assets/east29/delta.land",FileAccess.READ)
		f.seek(14336)
		east.data=f.get_buffer(3585*2049*4).to_float32_array()
		f.close()
		f=FileAccess.open("res://assets/east30_marches/alps.land",FileAccess.READ)
		alps=f.get_buffer(2561*769*4).to_float32_array()
		f.close()
		bridge=Bridge.new(self)
		east.viaduct=bridge
		for key in ["fog","cedar","detail"]:bridge.resident[key]=load(Bridge.DIR+key+".res")
		bridge.build(self)
	func height(x,z):
		if east.ibera and x<.0 and z>4096.:return east.ibera.height(x,z)
		var m=x>4096. and z< -1024.
		var e=x>4096. and not m
		var scale=4. if e else 1.
		var data=east.data if e else (alps if m else north)
		var stride=3585 if e else (2561 if m else 2049)
		var u=clampf((x-(.0 if e else 4096. if m else -4096.))/4.,.0,stride-1.001)
		var v=clampf((z+(1024. if e else 4096.))/4.,.0,767.99999 if m else 2047.99999)
		var a=int(u)+int(v)*stride
		u-=int(u)
		v-=int(v)
		return scale*lerpf(lerpf(data[a],data[a+1],u),lerpf(data[a+stride],data[a+stride+1],u),v)

var w=World.new()
var b
var car
var bike
var checks=0
var errors=0
var drive=false

func check(good,text):
	checks+=1
	if good:return
	if errors<15:print("FAIL ",text)
	errors+=1

func _initialize():
	drive="--drive" in OS.get_cmdline_user_args()
	run.call_deferred()

func _sample(r):
	var query=PhysicsRayQueryParameters3D.new()
	query.collision_mask=1
	var space=w.get_world_3d().direct_space_state
	var grade=.0
	var smallest=INF
	var largest=.0
	var high=.0
	var mismatch=.0
	var ray_error=.0
	for j in r.line.size()-1:
		var p=r.line[j]
		var q=r.line[j+1]
		var d=q-p
		grade=maxf(grade,absf(d.y)/Vector2(d.x,d.z).length())
		for f in [.0,.41,.93]:
			var c=p.lerp(q,f)
			var x=r.right[j].lerp(r.right[j+1],f)
			for width in [-.977,-.72,-.393,.0,.391,.73,.979]:
				var probe=c+x*lerpf(r.rim[j],r.rim[j+1],f)*width
				var y=w.height(probe.x,probe.z)
				var gap=probe.y-y
				smallest=minf(smallest,gap)
				largest=maxf(largest,gap)
				check(gap>-.022,"terrain penetrates at "+str(probe))
				var got=b.deck(probe,y)
				var error=absf(got-probe.y)
				mismatch=maxf(mismatch,error)
				check(error<.04,"height mismatch at "+str(probe)+" / "+str(got))
				if gap>3.1:check(b.deck(Vector3(probe.x,y,probe.z),y)==y,"deck pull below bridge")
				if absf(width)<.85:
					query.from=probe+UP*.84
					query.to=probe-UP*.67
					var hit=space.intersect_ray(query)
					var delta=absf(hit.position.y-probe.y) if hit else 1.7
					ray_error=maxf(ray_error,delta)
					check(delta<.051,"physics miss at "+str(probe)+" δ "+str(delta))
		if j%19==0 and j>56 and j<r.line.size()-19:
			for side in [-1.,1.]:
				query.from=p+UP*.634
				query.to=p+UP*.634+r.right[j]*7.*side
				check(not space.intersect_ray(query).is_empty(),"rail "+str(p))
				check(b.deck(query.to,-999.)< -991.,"edge "+str(p))
			check(absf(bike.surface(p)-p.y)<.021 and absf(car.surface(p)-p.y)<.021,"vehicle survey")
		if r.air[j]<18.:
			check(b.trail(p.x,p.z)<.081,"reserve roadside")
	for point in [r.line[0],r.line[-1]]:
		check(absf(w.height(point.x,point.z)-point.y)<.093,"smooth tie to terrain")
	print(r.id," grade ",grade," clearance ",smallest," .. ",largest," sampler Δ ",mismatch," ray Δ ",ray_error)

func _drive(r,reverse,speed):
	var size=r.line.size()
	var sign0=-1 if reverse else 1
	var first=size-1 if reverse else 0
	var p=r.line[first]+r.right[first]*sign0*2.216
	car.pos=p
	car.speed=speed
	car.yaw=.0
	bike.pos=p
	bike.speed=speed
	bike.vertical=.0
	var high=.0
	var folded=.0
	for i in range(1,size):
		var j=first+i*sign0
		var q=r.line[j]+r.right[j]*sign0*2.216
		for step in 5:
			var need=q-car.pos
			need.y=.0
			var heading=need.normalized()
			var dt=need.length()/(5.-step)/speed
			car.yaw=atan2(-heading.x,-heading.z)
			car.suspension(.0)
			if not car.move(dt,0.,null,[car]):
				check(false,"car stopped at "+str(car.pos)+" toward "+str(q))
				return
			if not bike._move(dt,heading):
				check(false,"bike stopped at "+str(bike.pos)+" toward "+str(q))
				return
		high=maxf(high,bike.pos.y-q.y)
		folded=maxf(folded,absf(car.pos.y-q.y))
		check(car.pos.distance_to(q)<.062,"car height "+str(q))
		check(bike.pos.distance_to(q)<.384,"bike height "+str(q))
	print("Drive ",r.id," ",sign0," ",speed," m/s  bike lift ",high,"  car error ",folded)

func run():
	root.add_child(w)
	w.setup()
	b=w.bridge
	car=Car.new(w,0)
	bike=Bike.new(w)
	for road in b.spans:
		w.player.position=road.line[48]
		for i in 15:b.step(.181)
		check(b.queue.is_empty() and b.assemblies.has(road.id),"bridge visible")
	await physics_frame
	for road in b.spans:
		_sample(road)
		if drive:
			for reverse in [false,true]:
				for speed in [6.,23.3,37.5]:_drive(road,reverse,speed)
	print("Viaduct check ",checks," tests ",errors," errors")
	w.east.viaduct=null
	w.free()
	bike=null
	car=null
	b=null
	quit(0 if errors==0 else 1)
