extends SceneTree
# Deterministic replay of both curb-to-curb walks at city junctions.
# Actor layout, lamp phase, start rule and pace match east29_life.gd.
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")

class Neighbours:
	extends RefCounted
	var life={"actors":{}}
	var trips=0
	func people_near(q,r):
		for a in life.actors.values():
			if q.distance_squared_to(a.node.position)<r*r:return true
		return false
	func reset(i,j):
		life.actors.clear()
		trips=0
		for n in 2:
			var f=Vector3.RIGHT if n==0 else Vector3.BACK
			var side=Vector3.BACK if n==0 else Vector3.RIGHT
			var p=Plan.node(i,j)+side*(10.11 if (i+j+n)%2==0 else -10.11)+Vector3.UP*.018
			var a=p-f*10.6
			var b=p+f*10.6
			var route={"a":a,"b":b,"role":"cross","control":n}
			life.actors[n]={"node":{"position":a},"row":route,"walking":false,"has_crossed":false,"to_b":true,"wait":.0,"pace":1.692}
	func tick(t,dt,zone):
		for actor in life.actors.values():
			var row=actor.row
			var dest=row.b if actor.to_b else row.a
			var p=actor.node.position
			actor.wait-=dt
			if not actor.has_crossed:
				if actor.wait>.0 or fposmod(t+(30. if row.control==1 else .0),60.)>11.34:continue
				var line=Vector2(row.b.x-row.a.x,row.b.z-row.a.z).normalized()
				var center=Vector2(row.a.x+row.b.x,row.a.z+row.b.z)*.5
				var ready=true
				for car in zone.near:
					if absf(car.f.dot(line))>.6:continue
					var d=car.p-center
					if absf(d.dot(line))<8.9 and absf(car.f.dot(d))<car.half+1.83:
						ready=false
						break
				if not ready:continue
				actor.has_crossed=true
				actor.walking=true
			actor.node.position=p.move_toward(dest,dt*1.692)
			if actor.node.position.distance_to(dest)<.02:
				actor.to_b=not actor.to_b
				actor.wait=3.4
				actor.walking=false
				actor.has_crossed=false
				trips+=1

var world=Flow.new()
var city=Neighbours.new()
var contact={}
var human={}
var crossed=0
var stopped=0
var over=0
var red_runs=0
var before_line={}
var before_color={}
var clock=.0
var simulation=0
var checks=0
var failure=0
var full=false
var uneven=false
var passes=0

func test(flag,text):
	checks+=1
	if flag:return
	failure+=1
	if failure<7:print("FAIL ",text)

func overlap(a,b):
	var d=b.p-a.p
	var cx=absf(a.f.dot(b.f))
	var sx=absf(a.f.cross(b.f))
	return absf(d.dot(a.f))<a.half+b.half*cx+b.width*sx-.125 and absf(d.cross(a.f))<a.width+b.width*cx+b.half*sx-.125 and absf(d.dot(b.f))<b.half+a.half*cx+a.width*sx-.125 and absf(d.cross(b.f))<b.width+a.half*sx+a.width*cx-.125

func check_scene(focus,age,lit):
	var active=[]
	for car in world.near:
		var d=car.p-focus
		if d.length_squared()>46.*46.:continue
		active.append(car)
		if age>7. and d.length_squared()<13.*13.:passes+=1
		if age<7.:continue
		if lit:
			for ped in city.life.actors.values():
				var q=ped.node.position
				var rel=Vector2(q.x,q.z)-car.p
				if absf(rel.dot(car.f))>car.half+.238 or absf(rel.cross(car.f))>car.width+.238:continue
				if not human.has(car.serial):print("PEDESTRIAN ",clock," ",car.serial," at ",car.p," ",q)
				human[car.serial]=human.get(car.serial,0)+1
			var north=absf(car.f.y)>.93
			var dir=Vector2(.0,signf(car.f.y)) if north else Vector2(signf(car.f.x),.0)
			if car.f.dot(dir)<.93 or absf(d.cross(dir))>7.17:continue
			var gap=-d.dot(dir)-car.half
			var hue=Plan.lamp_state(clock,north)
			if gap>=6.9 and gap<15. and car.speed<.1 and hue==0:
				stopped+=1
				if gap<12.64:over+=1
			if gap<12.84 and before_line.get(car.serial,-1.)>=12.84 and hue==0 and before_color.get(car.serial,1)==0:
				red_runs+=1
			before_line[car.serial]=gap
			before_color[car.serial]=hue
	for i in active.size():
		var a=active[i]
		for j in range(i+1,active.size()):
			var b=active[j]
			if a.p.distance_squared_to(b.p)>121. or age<7. or not overlap(a,b):continue
			var k=Vector2i(a.serial,b.serial)
			if not contact.has(k) and contact.size()<8:print("CONTACT ",clock," ",k," ",a.p," ",b.p," speed ",a.speed," ",b.speed," lanes ",world.paths.find(a.path)," ",world.paths.find(b.path))
			contact[k]=contact.get(k,0)+1

func area(i,j,frames):
	var center=Plan.grid(i,j)
	var lit=Plan.boulevard(i) and Plan.boulevard(j)
	city.reset(i,j)
	if not lit:city.life.actors.clear()
	if uneven:
		for a in city.life.actors.values():
			var arrive=posmod(i*97+j*211+a.row.control*47,118)*.099
			a.wait=arrive
			if (i+j+a.row.control)%3:
				a.node.position=a.row.b
				a.to_b=false
	var first=PackedFloat32Array()
	for v in world.buses:first.append(v.distance)
	before_line.clear()
	before_color.clear()
	for k in frames:
		var dt=(.024+.047*fposmod(k*.2813,1.)) if uneven else .068
		clock+=dt
		var t=Time.get_ticks_usec()
		world.update(dt,clock,Flow.INACTIVE,.0,center)
		simulation+=Time.get_ticks_usec()-t
		city.tick(clock,dt,world)
		check_scene(center,dt*k,lit)
	crossed+=city.trips
	print("region ",Vector2i(i,j)," people ",city.trips," contacts ",contact.size()," hits ",human.size()," stops over line ",over)
	if lit:
		# Late arrivals may miss the first phase and the last walk can
		# still be under way when leaving the test neighbourhood.
		var seconds=frames*(.0475 if uneven else .068)
		var available=seconds-(24. if uneven else 12.6)
		test(city.trips>=floori(available/30.),"completed curb crossings")
	if full:
		for n in world.buses.size():
			var delta=world.buses[n].distance-first[n]
			test(delta>87.,"bus blocked for two cycles %d (%.2f m)"%[n,delta])

func _initialize():
	world.community=city
	full="--long" in OS.get_cmdline_user_args()
	var range0=[Vector2i(-3,-3),Vector2i(0,0),Vector2i(3,3),Vector2i(-3,0),Vector2i(-2,0)]
	if full:range0.append_array([Vector2i(3,-3),Vector2i(-3,3),Vector2i(0,3),Vector2i(0,-3),Vector2i(3,0),Vector2i(0,-2),Vector2i(0,1),Vector2i(1,0)])
	uneven="--late" in OS.get_cmdline_user_args()
	if uneven:
		clock=19.618
		range0.reverse()
	var frames=1876 if full else 953
	if uneven:frames=roundi(frames*.068/.0475)
	for q in range0:area(q.x,q.y,frames)
	print("Walks ",crossed," contacts ",contact.size()," parked over ",over," / ",stopped," red arrivals ",red_runs," pedestrians ",human," avg us ",simulation/(frames*range0.size()))
	test(stopped>110 and passes>110,"fleet exercised")
	test(human.is_empty(),"pedestrian separation")
	test(over==0,"hold behind zebra")
	test(red_runs==0,"no red crossing")
	test(contact.is_empty(),"junction separation")
	print(checks," checks, ",failure," failures")
	quit(0 if not failure else 1)
