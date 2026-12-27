extends RefCounted
# Pure traffic state. No active wheels, colliders or labels are required
# for a vehicle on the far side of town. Distances follow the travelled arc,
# including each lane transition into a corner.
const Walkers=preload("res://scripts/east29_traffic_walkers.gd")
const Path=preload("res://scripts/east29_traffic_path.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const Job=preload("res://scripts/east29_traffic_jobs.gd")
enum { BUS, SEDAN, RIDER, TRIKE, PATROL }
const HALVES=[5.16,2.344,1.002,1.56,2.344]
const WIDTHS=[1.25,.927,.363,.651,.927]
const AXLES=[5.62,2.81,1.307,1.971,2.81]
const TYRES=[.467,.341,.242,.317,.341]
const OPEN=.761
const HOLD=6.72
const SERVICE=7
const INACTIVE=Vector2(10999.,9271.)

class Vehicle:
	var serial := 0
	var corridor := 0
	var elevation := Plan.BASE
	var grade := .0
	var crossfall := .0
	var ceiling := 20.
	var kind := 1
	var job := Job.NONE
	var path
	var following := -1
	var ahead := 1.e6
	var wait := .0
	var station := -1
	var stop_count := 0
	var distance := .0
	var speed := .0
	var heading := .0
	var turn := .0
	var lights := 0
	var door := .0
	var guest := .0
	var merging := .0
	var brake := false
	var warning := false
	var yield_to := .0
	var s := .0
	var p := Vector2.ZERO
	var f := Vector2.RIGHT
	var lateral := .0
	var free := .0
	var limit := .0
	var tint := 0
	var half := .0
	var width := .0
	var axle := .0
	var radius := .0
	var last := .0
	var local := false
	var evaluated := .0
	var graded_at := Vector2.INF

var paths=[]
var fleet=[]
var buses=[]
var patrol=null
var hired
var main
var community=null
var walkers=Walkers.new()
var previous=INACTIVE
var motion=Vector2.ZERO
var cars=[]
var scan=.0
var crossing=[]
var near=[]
var now=.0
var groups=[]
var cursor=0
var elapsed=.0
var next_group=.0
var last_focus=INACTIVE

const SURVEY="res://assets/east29_traffic/streets.res"
var geometry
var queued=[]

func route(bounds:Rect2i,clockwise=true,inner=false,coach=false):
	var record=geometry.get_meta("path_%d"%paths.size()) if geometry else null
	return Path.new(bounds,clockwise,inner,coach,record)

func _init(baked=true,staged=false,loaded=null):
	geometry=loaded
	if not loaded and baked and ResourceLoader.exists(SURVEY):geometry=load(SURVEY)
	for j in 13:groups.append([])
	queued.append([Rect2i(-3,-3,6,6),true,false,SERVICE,BUS])
	queued.append([Rect2i(-3,-3,6,6),true,true,1,PATROL])
	for i in range(1,7):
		for cw in [true,false]:
			if i==3 and cw:continue
			queued.append([Rect2i(-i,-i,i*2,i*2),cw,false,0,-1])
	# Two long orbital links also use the centre avenue. The interior
	# lane keeps through traffic apart from the buses and loading bays.
	for p in [Vector2i(-6,-6),Vector2i(0,0)]:
		queued.append([Rect2i(p,Vector2i(6,6)),true,true,23,-1])
	if not staged:
		while not queued.is_empty():prepare()

# Build at most one route on approach. Serial numbers and spawn spacing
# are identical to a synchronous load at a teleport destination.
func prepare():
	if queued.is_empty():return true
	var job=queued.pop_front()
	var line=route(job[0],job[1],job[2],job[4]==BUS)
	if job[4]==BUS:main=line
	var count=job[3] if job[3] else maxi(4,roundi(line.length/(113. if job[0].end.x%3 else 93.)))
	spawn(line,count,job[4])
	return queued.is_empty()

func spawn(path,n,kind=-1):
	paths.append(path)
	var start=fleet.size()
	var seed0=paths.size()*169.319
	var spacing=path.length/n
	var phase=path.platforms[0]-33. if kind==BUS else fmod(seed0,spacing)
	for i in n:
		var v=Vehicle.new()
		v.serial=fleet.size()
		v.path=path
		v.tint=posmod(v.serial*23+int(seed0),11)
		var role=posmod(i*17+int(seed0),11)
		v.kind=kind if kind>=0 else SEDAN
		if kind<0 and not path.express:
			if role in [2,7]:v.kind=RIDER
			elif role==5 and path.limit<12.:v.kind=TRIKE
		v.half=HALVES[v.kind]
		v.width=WIDTHS[v.kind]
		v.axle=AXLES[v.kind]
		v.radius=TYRES[v.kind]
		v.limit=path.limit*(.93+.064*sin(seed0+i*2.473))
		if v.kind==RIDER:v.limit=8.78
		if v.kind==TRIKE:v.limit=7.67
		if v.kind==PATROL:
			v.limit=19.44
			patrol=v
		if v.kind==BUS:
			v.limit=13.1
			buses.append(v)
		match v.kind:
			SEDAN:
				v.job=Job.city_sedan(v.serial,path.express,path.limit)
				if v.job==Job.SPRINKLER:v.limit=minf(v.limit,7.78)
				if v.job==Job.SCHOOL:v.limit=minf(v.limit,8.33)
			RIDER:v.job=Job.scooter(v.serial,0)
			TRIKE:v.job=Job.trike(v.serial,0)
		v.speed=v.limit*.77
		v.following=start+posmod(i+1,n) if n>1 else -1
		var spread=.0 if kind==BUS else .176*spacing*sin(seed0+1.558*i)
		locate(v,phase+i*spacing+spread)
		groups[v.serial%groups.size()].append(v)
		fleet.append(v)

func locate(v,s):
	v.s=wrapf(s,.0,v.path.length)
	v.wait=.0
	v.door=.0
	v.guest=.0
	v.merging=.0
	v.free=0.
	v.yield_to=.0
	v.lateral=.0
	if v.kind==BUS:v.station=v.path.next_station(v.s)
	place(v)

func place(v:Vehicle):
	var sample:Vector4=v.path.sample(v.s)
	v.heading=sample.z
	v.f=Vector2.from_angle(sample.z)
	v.p=Vector2(sample.x,sample.y)+Vector2(-v.f.y,v.f.x)*v.lateral
	v.turn=atan(v.axle*sample.w)
	var marker=sin(v.turn)
	v.lights=1 if marker>.091 else (-1 if marker<-.091 else 0)

func update(dt:float,clock:float,player:Vector2,reach:float=.0,watch:Vector2=INACTIVE):
	if dt<=.0:return
	var frame=clampf(dt,.0,.21)
	var ticks=maxi(1,ceili(frame/.061))
	var sub=frame/ticks
	var focus=player if watch==INACTIVE else watch
	if player!=INACTIVE and reach<.01 and player.distance_squared_to(previous)<5.*5.:
		motion=motion.lerp(((player-previous)/maxf(.003,dt)).limit_length(11.),1.-exp(-dt*21.))
	else:motion=Vector2.ZERO
	previous=player
	if focus.distance_squared_to(last_focus)>86.*86.:scan=.0
	now=clock
	for j in ticks:
		elapsed+=sub
		scan-=sub
		if scan<=.0:
			scan=.127
			last_focus=focus
			check_crossings(focus)
		# Foreground vehicles get a real physics tick. The rest are
		# distributed over thirteen batches, with elapsed-time integration.
		# Serial order is stable across teleports and entering a car.
		for v:Vehicle in near:
			drive(v,elapsed-v.evaluated,clock,player,reach)
			v.evaluated=elapsed
		while next_group<=elapsed:
			next_group+=.021
			for v in groups[cursor]:
				if v.local:continue
				drive(v,elapsed-v.evaluated,clock,player,reach)
				v.evaluated=elapsed
			cursor=(cursor+1)%groups.size()

# A few nearby roads intersect. A driver approaching a main boulevard
# from a residential street yields until the main lane has cleared.
func check_crossings(focus:Vector2):
	walkers.capture(community,now)
	crossing.clear()
	near.clear()
	for v:Vehicle in fleet:
		v.ahead=1.e6
		v.local=v.kind in [BUS,PATROL] or v.p.distance_squared_to(focus)<236.*236.
		if not v.local:continue
		if v.path.limit>12.:crossing.append(v)
		near.append(v)
	for v:Vehicle in near:
		if walkers.ready:
			if v.p.distance_squared_to(focus)<131.*131.:v.ahead=walkers.space(v,v.f,v.path)
		elif community and v.p.distance_squared_to(focus)<83.*83.:
			for d in [1.1,3.5,6.3,9.1,12.2,15.2]:
				if d>maxf(4.,v.speed*1.4):break
				var q=v.p+v.f*(v.half+d)
				if community.people_near(Vector3(q.x,2.5,q.y),maxf(1.51,v.width+.531)):
					v.ahead=minf(v.ahead,maxf(.0,d-2.491))
					break
		if v.path.limit>12.:continue
		for other:Vehicle in crossing:
			var delta=other.p-v.p
			if delta.length_squared()>53.*53.:continue
			var sine=v.f.cross(other.f)
			if absf(sine)<.683:continue
			var distance=delta.cross(other.f)/sine
			if distance<.0 or distance>28.:continue
			var gap=delta.cross(v.f)/sine
			if gap< -other.half-2. or gap>other.speed*2.33+other.half+3.9:continue
			var stop=distance-v.half-2.21
			if stop>-.47:v.ahead=minf(v.ahead,maxf(.0,stop))

static func dwell(v:Vehicle,dt:float,count:int):
	if v.guest>.0:
		v.guest=maxf(.0,v.guest-dt)
		return
	v.wait=maxf(.0,v.wait-dt)
	v.door=smoothstep(.0,OPEN,minf(HOLD-v.wait,v.wait))
	v.brake=true
	v.speed=.0
	v.lights=-1 if v.wait<1.317 else 1
	if v.wait<=.0:
		v.station=(v.station+1)%count
		v.merging=2.53

static func indicator(v:Vehicle,dt:float,gap:float):
	v.merging=maxf(.0,v.merging-dt)
	if absf(v.turn)>.14:return
	if gap<clampf(v.speed*2.75+4.13,11.4,34.):v.lights=1
	elif v.merging>.0:v.lights=-1

func drive(v:Vehicle,dt:float,clock:float,player:Vector2,reach:float):
	var bus:bool=v.kind==BUS
	if bus and v.wait>.0:
		dwell(v,dt,Stops.NAMES.size())
		return
	var target:float=v.limit
	var brake_rate:float=3.96 if bus else 5.38
	var accelerate:float=2.38 if bus else (2.71 if v.kind==TRIKE else 3.8)
	var stop:float=v.ahead
	var station_gap:float=INF
	if bus:
		station_gap=fposmod(v.path.platforms[v.station]-v.s,v.path.length)
		stop=minf(stop,station_gap)
	if v.following>=0:
		var leader:Vehicle=fleet[v.following]
		var gap:float=fposmod(leader.s-v.s,v.path.length)-leader.half-v.half
		stop=minf(stop,maxf(.0,gap-2.41))
		if gap<7.6+.78*v.speed:target=minf(target,maxf(.0,leader.speed+(gap-4.6-.61*v.speed)*.61))
	if not v.path.signals.is_empty():
		var node=v.path.next_signal(v.s)
		var line:float=fposmod(node.s-v.s,v.path.length)
		if line<68. and line>=v.half-.12:
			var hue=Plan.lamp_state(clock,node.north)
			var gap=maxf(.0,line-v.half)
			if hue==0 or (hue==1 and gap>v.speed*v.speed/(2.*brake_rate)+.67):
				stop=minf(stop,gap)
	var bend:float=v.path.bend_gap(v.s)
	var turn_speed=4.16 if bus else 5.94
	if absf(v.turn)>.12:target=minf(target,turn_speed)
	elif bend<42.:target=minf(target,sqrt(turn_speed*turn_speed+5.73*bend))
	if v.kind==PATROL:
		v.warning=fposmod(clock+13.,81.)<30.
		if not v.warning:target=minf(target,13.41)
	elif patrol.warning:
		var delta=patrol.p-v.p
		if delta.length_squared()<58.*58. and absf(delta.cross(v.f))<7.2 and v.f.dot(patrol.f)>.57:
			if delta.dot(v.f)<6.:v.yield_to=1.68
	v.yield_to=maxf(.0,v.yield_to-dt)
	var shift=.49 if v.kind==RIDER else .0
	if v.yield_to>.0:
		target=minf(target,5.07)
		shift=minf(.55,shift+.44)
	if absf(v.turn)>(.011 if bus else .07) or bend<14. or station_gap<23.:shift=.0
	v.lateral=move_toward(v.lateral,shift,dt*.72)
	if v.local:
		for car in cars:
			var offset=car.p-v.p
			if offset.length_squared()>62.*62. or absf(car.pos.y-Plan.BASE)>2.18:continue
			var c=absf(car.f.dot(v.f))
			var s=absf(car.f.cross(v.f))
			if absf(offset.cross(v.f))>v.width+car.width*c+car.half*s+.226:continue
			var front=offset.dot(v.f)
			if front>.0:
				var gap=maxf(.0,front-v.half-car.half*c-car.width*s-.998)
				stop=minf(stop,gap)
				if gap<11.:brake_rate=8.12
	var delta:Vector2=player-v.p
	if delta.length_squared()<67.*67.:
		if motion.length_squared()>.119:
			stop=minf(stop,Walkers.straight(delta,v.f,v.half,v.width,v.speed,motion))
		var front=delta.dot(v.f)
		var span=.497+reach
		var nose=1.14+reach
		if hired and reach>.0:
			# A hired car is longer than it is wide. The pedestrian's
			# circular envelope used to lock both oncoming lanes on bends.
			var a=absf(v.f.dot(hired.f))
			var b=absf(v.f.cross(hired.f))
			span=hired.width*a+hired.half*b+.048
			nose=hired.half*a+hired.width*b+.651
		if front>.0 and absf(delta.cross(v.f))<v.width+span:
			var clearance=maxf(.0,front-v.half-nose)
			stop=minf(stop,clearance)
			if clearance<16.:brake_rate=8.24
	if stop<65.:
		target=minf(target,sqrt(2.*brake_rate*maxf(.0,stop-.031)))
		if stop<.19:target=minf(.391,maxf(.0,stop*7.9))
	v.last=v.speed
	v.speed=move_toward(v.speed,target,dt*(brake_rate if target<v.speed else accelerate))
	var travel:float=minf(stop,v.speed*dt)
	v.brake=v.speed+.023<v.last or target<.416
	if v.speed*dt>travel+.0001:v.speed=travel/dt
	v.distance+=travel
	v.ahead=maxf(.0,v.ahead-travel)
	v.s=wrapf(v.s+travel,.0,v.path.length)
	if bus and station_gap-travel<.031:
		dock(v,v.station)
		return
	place(v)
	if bus:indicator(v,dt,station_gap-travel)

func dock(v:Vehicle,id:int):
	v.station=id
	v.s=main.platforms[id]
	v.wait=HOLD
	v.stop_count+=1
	v.speed=.0
	v.brake=true
	v.lateral=.0
	v.door=.0
	place(v)
	v.guest=.0
	v.merging=.0
	v.lights=1

func at_stop(id,open_only=true):
	for v in buses:
		if v.station!=id or v.wait<=.0:continue
		if open_only and (v.door<.79 or v.wait<OPEN):continue
		return v
	return null

func soonest(id):
	var nearest=null
	var gap=INF
	for v in buses:
		var span=fposmod(main.platforms[id]-v.s,main.length)
		if span<gap:
			gap=span
			nearest=v
	return nearest

# Explicit "wait for next service" action. Shift the bus timetable as a
# whole during the transition. Preserve headways and never advance a save,
# its weather or the day of service just because the player boarded.
func wait_for(id):
	scan=.0
	var already=at_stop(id,false)
	if already:
		already.wait=HOLD-OPEN
		already.door=1.
		return already
	var selected=soonest(id)
	var skip=fposmod(main.platforms[id]-selected.s,main.length)
	for v in buses:
		locate(v,v.s+skip)
		v.evaluated=elapsed
		v.speed=minf(v.limit,7.92)
	dock(selected,id)
	selected.wait=HOLD-OPEN
	selected.door=1.
	return selected

func resume_bus(id,serial):
	var rider=buses[posmod(serial,buses.size())]
	var shift=main.platforms[id]-rider.s
	for v in buses:locate(v,v.s+shift)
	dock(rider,id)
	rider.wait=HOLD-OPEN
	rider.door=1.
	return rider
