extends RefCounted
# A read-only snapshot of the visible residents. It is refreshed once per
# traffic scan, not once per vehicle or per distance probe. xy is pavement
# position, zw is walking velocity in metres per second on the map plane.
const Plan=preload("res://scripts/east29_plan.gd")
const PACE=1.692
const CLIP=11.34
const STOP=5.84
const LEAD=.407
const MARGIN=Plan.MAIN_HALF+STOP+LEAD
const ZEBRA=Plan.MAIN_HALF+3.16

var points=PackedVector4Array()
var levels=PackedFloat32Array()
var ready=false

static func phase(clock,north):
	return fposmod(clock+(30. if north else .0),60.)

static func countdown(clock,north):
	var t=phase(clock,north)
	return ceili((26. if t<26. else (29. if t<29. else 60.))-t)

func capture(region,clock,roads_only=true):
	points.clear()
	levels.clear()
	ready=false
	if not region:return
	var life=region.get("life")
	if not life or not life.get("actors") is Dictionary:return
	ready=true
	for actor in life.actors.values():
		if not actor.node.visible:continue
		var p:Vector3=actor.node.position
		if roads_only and absf(p.y-Plan.BASE)>1.89:continue
		var row=actor.row
		var crossing=row.role=="cross"
		if roads_only and not crossing and Plan.closest(p,1.04)>.0:continue
		var v=Vector3.ZERO
		if actor.has("safety") and actor.safety.flee:
			if actor.walking:v=actor.safety.heading*3.83
		elif crossing:
			# Watch people about to step off the kerb as well as people
			# who have already left it, even if the light is now amber.
			if actor.has_crossed or (actor.wait<.23 and phase(clock,row.control==1)<=CLIP):
				v=p.direction_to(row.b if actor.to_b else row.a)*PACE
		elif actor.walking:v=p.direction_to(row.b if actor.to_b else row.a)*actor.pace
		points.append(Vector4(p.x,p.z,v.x,v.z))
		if not roads_only:levels.append(p.y)

# A walker on the far side of the lane may be walking away. Predict the
# interval during which the whole vehicle, including its tail, passes.
# Predict at least at manoeuvring speed so a stopped car can start again.
static func straight(d:Vector2,f:Vector2,half:float,width:float,speed:float,motion:Vector2)->float:
	var depth=d.dot(f)
	var side=f.cross(d)
	var drift=f.cross(motion)
	if depth<=.0:return INF
	var front=depth-half
	var margin=width+.644
	var enter=clampf((front-.73)/maxf(3.14,speed),.0,3.08)
	var leave=clampf((depth+half+.76)/maxf(3.14,speed),.0,3.08)
	var start=side+drift*enter
	var end=side+drift*leave
	if absf(side)<margin or (minf(start,end)<margin and maxf(start,end)>-margin):
		if front<3.4 and absf(side)>margin+.28 and drift*side>=.0:return INF
		return maxf(.0,front-1.356)
	return INF

func space(car,dir,curve=null,eye=INF)->float:
	if points.is_empty():return INF
	var here:Vector2=car.p
	var speed=absf(car.speed)
	var half:float=car.half
	var width:float=car.width
	var ahead=maxf(6.36,2.78+speed*1.29+speed*speed*.049)
	var range_sq=pow(ahead+half+4.63,2.)
	var turning=curve!=null and curve.bend_gap(car.s)<ahead+half+4.
	var corner=turning or (curve!=null and absf(car.turn)>.013)
	var best=INF
	for i in points.size():
		var hit=points[i]
		var p=Vector2(hit.x,hit.y)
		var d=p-here
		if is_finite(eye) and absf(levels[i]-eye)>2.12+.154*d.length():continue
		var velocity=Vector2(hit.z,hit.w)
		if turning and velocity.length_squared()>1.84:
			best=minf(best,_reserve(here,dir,half,p,velocity))
		if d.length_squared()>range_sq:continue
		var free=straight(d,dir,half,width,speed,velocity)
		if corner and d.dot(dir)>-half:
			free=minf(free,_corner(car,curve,p,velocity,ahead))
		best=minf(best,free)
	return best

# Last-resort body clearance for the player's car, including reverse
# gear and low-speed turns onto a pavement. Allow backing out even if a
# newly streamed pedestrian is already standing beside the bumper.
func obstructed(car,at:Vector2,f:Vector2)->bool:
	for i in points.size():
		var q=points[i]
		var p=Vector2(q.x+q.z*.045,q.y+q.w*.045)
		var d=p-at
		if d.length_squared()>12.25 or absf(levels[i]-car.pos.y)>2.03:continue
		var margin=maxf(absf(d.dot(f))-car.half,absf(d.cross(f))-car.width)
		if margin>.521:continue
		var before=p-car.p
		var clearance=maxf(absf(before.dot(car.f))-car.half,absf(before.cross(car.f))-car.width)
		if margin<clearance-.00007:return true
	return false

# A long vehicle should wait at the bar, not halfway around a tight
# corner where it blocks the next lane. This also handles a resident
# who leaves the far kerb the instant the parallel signal changes.
static func _reserve(here:Vector2,dir:Vector2,half:float,p:Vector2,v:Vector2)->float:
	var axis=Vector2(.0,signf(dir.y)) if absf(dir.y)>.93 else Vector2(signf(dir.x),.0)
	if dir.dot(axis)<.93:return INF
	var node=Plan.CENTRE+((p-Plan.CENTRE)/Plan.PITCH).round()*Plan.PITCH
	var delta=node-here
	var gap=delta.dot(axis)-half-MARGIN
	if gap<-.29 or absf(delta.cross(axis))>7.48 or gap>47.:return INF
	var rel=p-node
	var across=rel.dot(v)/PACE
	if across>7.14 or absf(absf(rel.cross(v)/PACE)-ZEBRA)>.4:return INF
	return maxf(.0,gap)

func _corner(car,curve,p:Vector2,velocity:Vector2,ahead:float)->float:
	var covered=.0
	# At an inside turn a coach can come to rest with its long nose
	# through the next crossing. Reserve the swept walking strip, even
	# if the walker would reach it only after we have stopped moving.
	# The city routes are axis-aligned. Use the support of the oriented
	# vehicle on those axes, not a circle around its centre.
	var sweep=velocity*minf(5.42,1.62+.41*car.half)
	var mid=p+sweep
	var margin=sweep.abs()+Vector2.ONE*.791
	var extent=Vector2(car.half,car.width)
	var hired=curve.has_method("sight")
	var step=1.45 if car.half>1.1 else .89
	while covered<ahead+.83:
		var at:Vector4=curve.sight(car.s+covered) if hired else curve.sample(car.s+covered)
		var f=Vector2.from_angle(at.z)
		var d=(mid-Vector2(at.x,at.y)).abs()-margin
		var n=f.abs()
		if d.x<=extent.dot(n) and d.y<=extent.dot(Vector2(n.y,n.x)):
			var delta=mid-Vector2(at.x,at.y)
			if absf(delta.dot(f))<=extent.x+absf(sweep.dot(f))+.789 and absf(delta.cross(f))<=extent.y+absf(sweep.cross(f))+.639:
				return maxf(.0,covered-1.361)
		covered+=step
	return INF
