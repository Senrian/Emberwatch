extends RefCounted
# A corridor is activated on the approach to its surveyed roads. Coach runs
# and through traffic share one following order and keep their spacing when
# a passenger requests the next departure. Distances are in metres.
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const SCALE=Vector3(.936,.944,.8365)
const ID_BASE=10000
const PITCH=219.
const REGULAR=6
const INTERVAL=.237

class Line:
	var line
	var title
	var color
	var points:PackedVector2Array
	var distances:PackedFloat32Array
	var angles:PackedFloat32Array
	var curve:PackedFloat32Array
	var limits:PackedFloat32Array
	var stops=[]
	var names=[]
	var platforms=PackedFloat32Array()
	var length=.0
	func _init(source):
		line=source.line
		title=source.title
		color=source.color
		points=source.points
		distances=source.distances
		angles=source.angles
		curve=source.curve
		limits=source.limits
		length=distances[-1]
		stops=source.stops.duplicate(true)
		for stop in stops:
			names.append(stop.name)
			platforms.append(stop.s)
	func next_station(s):
		return platforms.bsearch(s)%platforms.size()
	func sample(v):
		var j=clampi(distances.bsearch(v.s),1,distances.size()-1)
		var i=j-1
		var u=clampf((v.s-distances[i])/(distances[j]-distances[i]),.0,1.)
		v.heading=lerp_angle(angles[i],angles[j],u)
		v.f=Vector2.from_angle(v.heading)
		v.p=points[i].lerp(points[j],u)
		var curvature=lerpf(curve[i],curve[j],u)
		v.turn=atan(v.axle*curvature)
		v.lights=1 if v.turn>.103 else (-1 if v.turn<-.103 else 0)
		v.ceiling=lerpf(limits[i],limits[j],u)

var main
var fleet=[]
var buses=[]
var near=[]
var elapsed=.0
var batch=.0
var population=0
var first=0
var scan=.0

func _init(source):
	main=Line.new(source)
	first=ID_BASE+(main.line-101)*1000
	var count=maxi(4,roundi(main.length/(PITCH*REGULAR)))
	population=3 if main.line==113 else count*REGULAR
	var interval=main.length/population
	for i in population:
		var v=Flow.Vehicle.new()
		v.corridor=main.line
		v.path=main
		v.serial=first+i
		var seed0=posmod(i*23+main.line*7,29)
		v.tint=seed0%11
		v.kind=Flow.SEDAN
		v.limit=16.68+.167*seed0
		if i%REGULAR==0:
			v.kind=Flow.BUS
			v.limit=17.5
			buses.append(v)
		elif seed0 in [1,6,17]:
			v.kind=Flow.RIDER
			v.limit=10.4
		elif seed0 in [8,19] and main.line!=104:
			v.kind=Flow.TRIKE
			v.limit=9.6
		match v.kind:
			Flow.SEDAN:v.job=Flow.Job.country_sedan(v.serial,main.line)
			Flow.RIDER:v.job=Flow.Job.scooter(v.serial,main.line)
			Flow.TRIKE:v.job=Flow.Job.trike(v.serial,main.line)
		if main.line==113:v.limit=minf(v.limit,8.3)
		v.half=Flow.HALVES[v.kind]
		v.width=Flow.WIDTHS[v.kind]
		v.axle=Flow.AXLES[v.kind]
		v.radius=Flow.TYRES[v.kind]
		if v.kind==Flow.BUS:
			v.half*=SCALE.z
			v.width*=SCALE.x
			v.axle*=SCALE.z
			v.radius*=SCALE.y
		var spread=.0 if v.kind==Flow.BUS else .174*interval*sin(i*1.843+main.line)
		v.following=(i+1)%population
		locate(v,main.platforms[0]-41.+interval*i+spread)
		fleet.append(v)

func at_stop(id,open_only=true):
	for v in buses:
		if v.station!=id or v.wait<=.0:continue
		if open_only and (v.door<.79 or v.wait<Flow.OPEN):continue
		return v
	return null

func soonest(id):
	var chosen=null
	var gap=INF
	for v in buses:
		var span=fposmod(main.platforms[id]-v.s,main.length)
		if span<gap:
			gap=span
			chosen=v
	return chosen

func locate(v,s):
	v.s=wrapf(s,.0,main.length)
	v.wait=.0
	v.door=.0
	v.guest=.0
	v.merging=.0
	v.ahead=1.e6
	v.brake=false
	v.evaluated=elapsed
	if v.kind==Flow.BUS:v.station=main.next_station(v.s)
	main.sample(v)
	v.speed=minf(v.limit*.637,v.ceiling)

func dock(v,id):
	v.station=id
	v.s=main.platforms[id]
	v.stop_count+=1
	v.speed=.0
	v.door=.0
	v.wait=Flow.HOLD
	v.brake=true
	main.sample(v)
	v.guest=.0
	v.merging=.0
	v.lights=1

func shift(v,s):
	var delta=s-v.s
	for agent in fleet:locate(agent,agent.s+delta)
	scan=.0

func wait_for(id):
	var bus=at_stop(id,false)
	if not bus:
		bus=soonest(id)
		shift(bus,main.platforms[id])
		dock(bus,id)
	bus.wait=Flow.HOLD-Flow.OPEN
	bus.door=1.
	return bus

func by_serial(serial):
	var i=clampi(serial-first,0,population-1)
	return fleet[i] if fleet[i].kind==Flow.BUS else buses.front()

func resume_bus(id,serial):
	var v=by_serial(serial)
	shift(v,main.platforms[id])
	dock(v,id)
	v.wait=Flow.HOLD-Flow.OPEN
	v.door=1.
	return v

# Version 2.9 listed both directions of the mountain service before
# Bai Fan airfield joined the line. The route itself is unchanged. Keep
# the same destination and origin, then find the next stop by chainage.
func migrate(saved,vehicle):
	if main.line!=108 or saved.has("stages"):return saved
	var indices=[]
	for id in main.stops.size():
		if main.stops[id].site!=142:indices.append(id)
	if indices.size()==main.stops.size():return saved
	var next=vehicle.station
	var old=int(saved.get("station",-1))
	if old>=indices.size() or old<0:return saved
	var result=saved.duplicate()
	for key in ["stop","origin"]:
		var station=int(result.get(key,-1))
		if station>=0 and station<indices.size():result[key]=indices[station]
	result.station=indices[old] if float(result.get("wait",.0))>.0 else next
	return result

func restore_phase(s,serial):
	var v=by_serial(serial)
	shift(v,s)
	return v

func select(focus:Vector2):
	near.clear()
	for v in fleet:
		v.local=v.p.distance_squared_to(focus)<236.*236.
		if v.local:near.append(v)
		else:v.ahead=1.e6

func step(dt):
	# A 4 Hz staggered update is enough beyond the visible road. Inside
	# the local neighbourhood every vehicle gets the normal physics tick.
	elapsed+=dt
	for v in near:
		move(v,minf(.32,elapsed-v.evaluated))
		v.evaluated=elapsed
	batch+=dt
	if batch<INTERVAL:return
	batch=fposmod(batch,INTERVAL)
	for v in fleet:
		if v.local:continue
		move(v,minf(.34,elapsed-v.evaluated))
		v.evaluated=elapsed

func move(v:Flow.Vehicle,dt:float):
	if dt<=.0:return
	var coach=v.kind==Flow.BUS
	if coach and v.wait>.0:
		Flow.dwell(v,dt,main.stops.size())
		return
	var front:Flow.Vehicle=fleet[v.following]
	var room=fposmod(front.s-v.s,main.length)-front.half-v.half
	var stop=minf(v.ahead,maxf(.0,room-2.591))
	var station=INF
	if coach:
		station=fposmod(main.platforms[v.station]-v.s,main.length)
		stop=minf(stop,station)
	var target=minf(v.limit,v.ceiling)
	if room<9.+v.speed*.81:
		target=minf(target,maxf(.0,front.speed+(room-4.671-.687*v.speed)*.537))
	if stop<73.:
		var braking=3.768 if coach else 4.63
		target=minf(target,sqrt(2.*braking*maxf(.0,stop-.031)))
		if stop<.193:target=minf(.437,maxf(.0,stop*7.81))
	var rate=(2.11 if coach else 3.49) if v.speed<target else (4.13 if coach else 5.2)
	if v.ahead<12. and target<v.speed:rate=maxf(8.1,rate)
	var speed=move_toward(v.speed,target,dt*rate)
	var travel=minf(stop,speed*dt)
	v.brake=speed+.023<v.speed or target<.372
	v.speed=travel/dt
	v.s=wrapf(v.s+travel,.0,main.length)
	v.distance+=travel
	v.ahead=maxf(.0,v.ahead-travel)
	if coach and station-travel<.031:
		dock(v,v.station)
		return
	main.sample(v)
	if coach:Flow.indicator(v,dt,station-travel)
