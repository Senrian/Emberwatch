extends "res://scripts/east29_traffic_flow.gd".Vehicle
# The family car uses the same dimensions as the traffic simulation. Only
# these three cars have suspension, four contact patches and parking records.
const Bounds=preload("res://scripts/range_limits.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const START=[Vector3(6748.,2.5,1139.),Vector3(7304.,2.5,1740.),Vector3(-1014.,2.684,6538.)]
const YAW=[PI*.5,-PI*.5,-PI*.5]
const UP=Vector3.UP
const X=Vector3.RIGHT
const FWD=Vector3.FORWARD
const PROBES=[Vector3(-.84,.562,-2.18),Vector3(.84,.562,-2.18),Vector3(.0,.468,-2.342),Vector3(-.839,1.04,-.671),Vector3(.839,1.04,-.671),Vector3(.0,1.399,-.612)]
var w
var g
var pos=Vector3.ZERO
var yaw=.0
var index=0
var beam=true
var slope=.0
var bank=.0
var lean=.0
var heave=.0
var bounce=.0
var impact=.0
var avoid=.0
var query=PhysicsRayQueryParameters3D.new()
var surface_gaps=PackedFloat32Array([0.,0.,0.,0.])
var road=0
var brake_pitch=.0
var slip=.0
var community=null
# Player-controlled driving also covers sidewalks and village roads
# that aren't part of a bus lane. Only the actively driven car scans.
var walkers=Flow.Walkers.new()
var next_walk=.0
var tour=preload("res://scripts/east29_traffic_tour.gd").new()
var rivers
var highlands

func _init(world,id):
	w=world
	g=w.g
	index=id
	serial=-1-id
	kind=Flow.SEDAN
	half=Flow.HALVES[kind]
	width=Flow.WIDTHS[kind]
	axle=Flow.AXLES[kind]
	radius=Flow.TYRES[kind]
	tint=[2,4,5][id]
	if w.get("east") and w.east.has_method("people_near"):community=w.east
	query.exclude=[w.land.geo.get_rid(),g.player.get_rid()]
	query.collision_mask=1
	reset()

func reset():
	tour.restore({})
	parked(START[index],YAW[index])
	beam=true

func surface(q):
	var y=w.height(q.x,q.z)
	if absf(q.x+994.)<40. and absf(q.z-6556.)<23.:return maxf(2.684,y)
	if absf(q.x-5592.)<20. and absf(q.z-1982.)<20.:return maxf(2.634,y)
	return w.land.east.deck(q,y)

func parked(q,angle):
	next_walk=.0
	walkers.ready=false
	tour.idle()
	pos=Bounds.clamp_position(q,3.)
	pos.y=surface(pos)
	yaw=wrapf(angle,-PI,PI)
	speed=.0
	turn=.0
	lean=.0
	heave=.0
	bounce=.0
	brake_pitch=.0
	slip=.0
	impact=.0
	avoid=.0
	brake=false
	lights=0
	project()
	suspension(.0)

func project():
	p=Vector2(pos.x,pos.z)
	f=Vector2(-sin(yaw),-cos(yaw))
	heading=f.angle()

func state():
	return {"pos":pos,"yaw":yaw,"beam":beam,"tour":tour.state()}

func restore(data):
	if not data is Dictionary:
		reset()
		return
	var q=data.get("pos",START[index])
	var angle=data.get("yaw",YAW[index])
	if not q is Vector3 or not q.is_finite() or not (angle is float or angle is int) or not is_finite(angle):
		reset()
		return
	parked(q,angle)
	beam=data.get("beam",true)==true
	tour.restore(data.get("tour",{}))

func blocked(a,b):
	query.from=a
	query.to=b
	return not g.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func dismount(flow):
	var right=X.rotated(UP,yaw)
	var forward=FWD.rotated(UP,yaw)
	# A car parked along a right-hand curb has its driver door in the
	# adjacent lane. Prefer the footway, then probe the other exits.
	var side=right*1.659
	if Plan.blocks(p,8.) and Plan.closest(pos-side)<.0 and Plan.closest(pos+side)>.247:
		side=-side
	for offset in [-side,side,-forward*3.124,forward*3.124]:
		var q=pos+offset
		q.y=surface(q)+.178
		if absf(q.y-pos.y)>1.104 or not Bounds.contains(q,1.0):continue
		if water(q)>q.y+.136:continue
		if blocked(pos+UP,q+UP) or blocked(q,q+UP*1.81):continue
		var boots=q+UP*.476
		if blocked(boots-right*.397,boots+right*.397) or blocked(boots-forward*.397,boots+forward*.397):continue
		if community and community.people_near(q,.804):continue
		var travel=Vector2(q.x,q.z)
		var safe=true
		if flow and flow.get("cars") is Array:
			for other in flow.cars:
				if other==self or absf(other.pos.y-q.y)>2.01:continue
				var other_delta=travel-other.p
				if absf(other_delta.dot(other.f))<other.half+.583 and absf(other_delta.cross(other.f))<other.width+.583:
					safe=false
					break
			if not safe:continue
		if flow:
			for v in flow.near:
				if absf(q.y-v.elevation)>3.18:continue
				var d=travel-v.p
				if absf(d.cross(v.f))>v.width+.599:continue
				if d.dot(v.f)>-v.half-.529 and d.dot(v.f)<v.half+1.4+.48*v.speed:
					safe=false
					break
		if safe:return q
	return null

func water(q):
	var level=-8.
	if rivers:level=maxf(level,rivers.wet_level(q))
	if highlands and q.x<.0 and q.z<.0:level=maxf(level,highlands.wet_level(q))
	return level

func suspension(dt):
	if not rivers and w.get("rivers") and w.rivers.has_method("wet_level"):rivers=w.rivers
	if not highlands and w.get("westalpine") and w.westalpine.has_method("wet_level"):highlands=w.westalpine
	tour.depth=maxf(.0,water(pos)-pos.y)
	var right=X.rotated(UP,yaw)
	var forward=FWD.rotated(UP,yaw)
	var i=0
	for side in [-1.,1.]:
		for d in [1.432,-1.378]:
			surface_gaps[i]=surface(pos+forward*d+right*(.849*side))-pos.y
			i+=1
	var h1=surface_gaps[0]
	var h2=surface_gaps[1]
	var h3=surface_gaps[2]
	var h4=surface_gaps[3]
	var front=atan2(h1+h3-h2-h4,2.*axle)
	var across=atan2(h3+h4-h1-h2,3.396)
	var alpha=1. if dt==.0 else 1.-exp(-dt*16.17)
	slope=lerpf(slope,clampf(front,-.44,.44),alpha)
	bank=lerpf(bank,clampf(across,-.39,.39),alpha)
	heave=lerpf(heave,clampf((h1+h2+h3+h4)*.25,-.072,.161),alpha)
	var roll=clampf(tan(turn)*speed*speed/axle,-9.,9.)*.0051
	lean=lerpf(lean,roll,alpha*.634)
	bounce=move_toward(bounce,.0,dt*.354)
	if w.land.east.deck(pos,-999.)> -990.:road=2
	elif Plan.closest(pos,.54)<.0 or w.land.apron(pos.x,pos.z):road=1
	elif absf(pos.x+994.)<40. and absf(pos.z-6556.)<23.:road=1
	elif absf(pos.x-5592.)<20. and absf(pos.z-1982.)<20.:road=1
	elif pos.x>=4096. and pos.z< -1024. and w.land.get("marches") and w.land.marches.trail(pos.x,pos.z)<4.5:road=1
	elif pos.x<.0 and pos.z>4096. and w.land.get("ibera") and w.land.ibera.trail(pos.x,pos.z)<4.74:road=1
	elif Plan.here(pos.x,pos.z) and w.land.east.trail(pos.x,pos.z)<5.:road=1
	else:road=0

# A swept rectangle on four separating axes. A car transitioning through a
# bend is checked again after each substep, even at low rendering rates.
func inside(q,dir,v,buffer=.0):
	var delta=v.p-q
	if delta.length_squared()>93.:return false
	# A patrol below a viaduct must not block traffic above it. At close
	# range the steepest supported grade changes height by under 1.38 m.
	if v.corridor and absf(v.elevation-pos.y)>3.46:return false
	if v.serial<0 and absf(v.pos.y-pos.y)>3.46:return false
	var cx=absf(dir.dot(v.f))
	var sx=absf(dir.cross(v.f))
	return absf(delta.dot(dir))<half+v.half*cx+v.width*sx+buffer and absf(delta.cross(dir))<width+v.half*sx+v.width*cx+buffer and absf(delta.dot(v.f))<v.half+half*cx+width*sx+buffer and absf(delta.cross(v.f))<v.width+half*sx+width*cx+buffer

func distance_available(flow,cars,backing):
	var ahead=1000.
	var dir=-f if backing else f
	if flow:
		for v in flow.near:
			var d=v.p-p
			if d.length_squared()>65.*65.:continue
			var forward=d.dot(dir)
			if tour.high and forward>1. and not backing and absf(d.cross(dir))<4.+.09*forward and absf(pos.y-v.elevation)<2.4+.12*forward:
				tour.dip=1.18
			if forward<.1 or absf(pos.y-v.elevation)>3.39+.165*forward:continue
			var c=dir.dot(v.f)
			var s=absf(dir.cross(v.f))
			var gap=forward-half-v.half*absf(c)-v.width*s
			var arrival=clampf(gap/maxf(1.,absf(speed)-v.speed*c),.0,1.2)
			var delta=d+v.f*(v.speed*arrival)
			var span=width+v.width*absf(c)+v.half*s
			if absf(delta.cross(dir))>span+.177 and absf(d.cross(dir))>span-.152:continue
			if c<-.793 and absf(delta.cross(dir))>span-.227:continue
			if gap<.0 and absf(d.cross(dir))>=span-.031:continue
			ahead=minf(ahead,maxf(.0,gap+minf(.0,c)*arrival*v.speed))
	for v in cars:
		if v==self:continue
		var d=v.p-p
		if d.length_squared()>60.*60.:continue
		if d.dot(dir)<.0 or absf(pos.y-v.pos.y)>3.39+.165*d.dot(dir):continue
		var c=absf(dir.dot(v.f))
		var s=absf(dir.cross(v.f))
		if absf(d.cross(dir))<width+v.width*c+v.half*s:
			ahead=minf(ahead,maxf(.0,d.dot(dir)-half-v.half*c-v.width*s))
	if walkers.ready:
		var pedestrian=walkers.space(self,dir,null,pos.y)
		ahead=minf(ahead,pedestrian)
		if pedestrian<maxf(2.67,speed*speed*.059+1.17):tour.yielding=.827
	elif community and Plan.blocks(p,39.):
		var count=clampi(ceili((speed*speed/22.8+2.5)/2.12),2,33)
		for j in count:
			var d=1.06+j*2.12
			var q=p+dir*(half+d)
			if community.people_near(Vector3(q.x,pos.y,q.y),1.652):
				ahead=minf(ahead,maxf(.0,d-2.275))
				break
	return ahead

func move(dt,angle,flow,cars):
	var heading_next=wrapf(yaw+angle,-PI,PI)
	var dir=FWD.rotated(UP,heading_next)
	var q=pos+dir*(speed*dt)
	if not Bounds.contains(q,3.) or maxf(absf(q.x),absf(q.z))<83.:return false
	var road_y=surface(q)
	if water(q)-road_y>maxf(.245,tour.depth+.001):
		tour.flood=1.48
		return false
	if absf(road_y-pos.y)>.144+.395*absf(speed*dt):return false
	q.y=road_y
	var at=Vector2(q.x,q.z)
	var next=Vector2(dir.x,dir.z)
	if walkers.ready and walkers.obstructed(self,at,next):
		tour.yielding=1.054
		return false
	if flow:
		for v in flow.near:
			if inside(at,next,v):return false
	for v in cars:
		if v!=self and inside(at,next,v):return false
	var forward=signf(speed)
	var nose=dir*2.05*forward
	var lip=surface(q+nose)
	if water(q+nose)-lip>maxf(.315,tour.depth+.001):
		tour.flood=1.48
		return false
	if absf(lip-q.y)>.991:return false
	var rotation=Basis.from_euler(Vector3(slope,heading_next,bank))
	for mount in PROBES:
		var local=Vector3(mount.x,mount.y,mount.z*forward)
		var end=q+rotation*local
		var start=pos+rotation*Vector3(local.x,local.y,.0)
		if blocked(start,end):return false
	pos=q
	yaw=heading_next
	distance+=speed*dt
	project()
	return true

func drive(dt,steer,throttle,reverse,stopping,boost,flow,cars):
	impact=maxf(.0,impact-dt)
	avoid=maxf(.0,avoid-dt)
	var start=distance
	tour.pre(self,dt,throttle,reverse)
	var wet=clampf(w.weather.wet,.0,1.)
	var grip=(1.-.173*wet)*(.718 if road==0 else .995)
	var wet_tyres=smoothstep(.003,.196,tour.depth)
	grip*=1.-.23*wet_tyres
	if tour.care>.0:grip=minf(1.05,grip*(1.045+wet*.055))
	var top=(37.5 if boost else 22.2)*(.686 if road==0 else 1.)
	if tour.depth>.0:top=lerpf(top,4.4,wet_tyres)
	var v=absf(speed)
	var braking=stopping or (reverse and speed>.0) or (throttle and speed<.0)
	var target=.0 if braking else (top if throttle else (-6.94 if reverse else .0))
	var rate=11.97 if braking else (1.77 if target==.0 else (7.69 if boost else 5.49))
	next_walk-=dt
	if next_walk<=.0:
		next_walk=.082
		walkers.capture(community,g.clock_s,false)
	var available=distance_available(flow,cars,speed<-.001 or (reverse and speed<=.0))
	# Driver assistance uses the current wet-road braking distance.
	# A stopped vehicle can always back away from a forward obstacle.
	if available<v*v/(31.9*grip)+.793 and (v>.71 or available<.427):
		target=.0
		rate=19.8
		if v>3.56:avoid=1.45
		braking=true
	last=speed
	speed=move_toward(speed,target,dt*rate*grip)
	brake=braking or tour.service>.0
	var suspension_load=(speed-last)/maxf(.0001,dt)
	brake_pitch=lerpf(brake_pitch,clampf(suspension_load*.00213,-.034,.014),1.-exp(-dt*7.8))
	# Low-speed parking uses the full rack. At speed limit steering
	# lock by available lateral grip, instead of snapping the chassis.
	var max_load=lerpf(12.71,8.98,smoothstep(7.,28.,v))*grip
	var limit=minf(.576,atan(axle*max_load/(v*v+.885)))
	var correction=clampf(steer,-1.,1.)*limit
	turn=move_toward(turn,-correction,dt*(2.558 if absf(steer)>.08 else 2.144))
	var lateral_accel=v*v*tan(turn)/axle
	slip=lerpf(slip,smoothstep(5.4*grip,10.3*grip,absf(lateral_accel)),1.-exp(-dt*5.42))
	var angle=-speed*dt*tan(turn)/axle
	var steps=maxi(1,ceili(absf(speed)*dt/.462))
	if absf(speed)>.0001:
		for j in steps:
			if not move(dt/steps,angle/steps,flow,cars):
				if absf(speed)>4.2 and impact<=.0 and tour.flood<=.0 and tour.yielding<=.0:
					bounce=.073
					g.sound("metal",-8,.69,pos)
					impact=.878
				speed=.0
				brake=true
				break
	suspension(dt)
	tour.update(self,dt,absf(distance-start),steer,wet,reverse)
	lights=tour.blink()
	return angle
