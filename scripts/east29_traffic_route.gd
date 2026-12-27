extends RefCounted
# Compact precomputed shortest routes. The traveller may miss a turn or
# reverse without requiring pathfinding or a scene-tree navigation server.
const Sites=preload("res://scripts/east29_sites.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const DATA="res://assets/east29_traffic/itinerary.res"
const CAPACITY=14
const PIN=-2
var network
var points:PackedVector2Array
var degree:PackedByteArray
var bins:Dictionary
var roads:Dictionary
var size=.0
var ends:PackedInt32Array
var toward:PackedInt32Array
var cost:PackedFloat32Array
var target=-1
var last=Vector2.INF
var next_update=.0
var on_road=false
var remaining=.0
var instruction=""
var leg=.0
var trace=PackedVector4Array()
var from=-1
var marker=Vector2.ZERO
var heading=.0
var updated=false
var disconnected=false

func _init(dataset=null,lazy=false):
	trace.resize(CAPACITY)
	trace.fill(Vector4.ZERO)
	if lazy and dataset==null:return
	install(dataset if dataset!=null else load(DATA))

func install(dataset):
	network=dataset
	points=network.get_meta("points")
	degree=network.get_meta("degree")
	bins=network.get_meta("bins")
	roads=network.get_meta("roads")
	size=network.get_meta("size")
	ends=network.get_meta("ends")
	last=Vector2.INF
	target=-1

static func mapped(p):
	return Plan.here(p.x,p.y) or (p.x>3056. and p.x<=4096. and p.y< -684. and p.y> -2592.)

func nearest(p):
	var cell=Vector2i((p/size).floor())
	var best=INF
	var found=-1
	for x in [-1,0,1]:
		for z in [-1,0,1]:
			var key=cell+Vector2i(x,z)
			if not bins.has(key):continue
			for i in bins[key]:
				var gap=points[i].distance_squared_to(p)
				if gap<best:
					best=gap
					found=i
	return found

func road(key,reverse=false):
	var result=PackedVector2Array()
	for i in roads[key]:result.append(points[i])
	if reverse:result.reverse()
	return result

func known(id):
	if not network:return false
	if id in Stops.AIR:return network.has_meta("airport_%d"%id)
	return Sites.valid(id) and id-Sites.FIRST<ends.size()

static func destination(id):
	return Stops.AIR[id] if id in Stops.AIR else Sites.pos(id)

func path(p,id):
	var result=PackedVector2Array()
	if not known(id):return result
	var at=nearest(p)
	if at<0:return result
	var links:PackedInt32Array=network.get_meta("toward_%d"%id)
	if links[at]<0:return result
	result.append(points[at])
	while at!=links[at] and result.size()<points.size():
		at=links[at]
		result.append(points[at])
	return result

func format(m):
	return ("%.1f 公里"%(m*.001)) if m>=1000. else "%d 米"%maxi(1,roundi(m))

func guiding():
	return target==PIN or known(target)

func hint():
	if target==PIN:return instruction
	if not known(target):return ""
	if disconnected:return "需搭渡船或飞机"
	if not on_road:return "直线 "+format(remaining)
	if remaining<27.:return "靠边停车"
	if leg>0.:return format(leg)+" "+instruction
	return instruction

func update(dt,vehicle,id,pin=Vector2.INF):
	updated=false
	next_update-=dt
	var valid=known(id)
	if id==PIN and not pin.is_finite():id=-1
	var changed=id!=target or (id==PIN and marker!=pin)
	if changed:
		target=id
		instruction=""
		remaining=.0
		if id==PIN:marker=pin
		elif valid:
			toward=network.get_meta("toward_%d"%target)
			cost=network.get_meta("metres_%d"%target)
			marker=destination(target)
	var p=vehicle.p
	if not changed and next_update>.0 and last.distance_squared_to(p)<8.*8.:return
	var facing=vehicle.heading
	if not changed and last.distance_squared_to(p)<.64 and absf(angle_difference(facing,heading))<.038:return
	updated=true
	last=p
	heading=facing
	next_update=.227
	trace.fill(Vector4.ZERO)
	leg=.0
	disconnected=false
	on_road=false
	if id==PIN:
		remaining=p.distance_to(marker)
		var rel=rad_to_deg(angle_difference(facing,(marker-p).angle()))
		var side="右" if rel>.0 else "左"
		instruction="目的地附近" if remaining<18. else ("正前方" if absf(rel)<6. else ("后方" if absf(rel)>166. else side+"侧 %d°"%roundi(absf(rel))))
		return
	if not valid:return
	from=nearest(p)
	remaining=p.distance_to(marker)
	disconnected=from>=0 and toward[from]<0
	on_road=from>=0 and not disconnected and points[from].distance_squared_to(p)<58.*58.
	if not on_road:
		instruction="沿道路接近"
		return
	var current=points[from]
	var aim=toward[from]
	var end=network.get_meta("airport_%d"%target) if target in Stops.AIR else ends[target-Sites.FIRST]
	var gap=current.distance_to(p)
	remaining=cost[from]+gap
	if from==end or p.distance_to(marker)<24.:
		remaining=p.distance_to(marker)
		instruction="靠边停车"
		return
	# Project the vehicle onto the centreline to avoid a 4 or 16 m step
	# in the distance count when it crosses into the next sample cell.
	var tangent=current.direction_to(points[aim])
	var error=p-current
	var offset=clampf(error.dot(tangent),-12.,12.)
	if absf(error.cross(tangent))<11.8:remaining=maxf(.0,cost[from]-offset)
	instruction="沿路直行"
	var reverse=tangent.dot(vehicle.f)<-.552 and gap<13.
	if reverse:instruction="择地掉头"
	var i=from
	var start=current
	var axis=tangent
	var n=0
	var walked=.0
	while i!=end and walked<1491. and n<CAPACITY:
		var j=toward[i]
		var dir=points[i].direction_to(points[j])
		var angle=axis.angle_to(dir)
		var at_turn=absf(angle)>.606 and degree[i]>=3
		if at_turn and leg<=.0 and not reverse:
			leg=maxf(.1,walked-offset)
			instruction="右转" if angle>.0 else "左转"
		if absf(angle)>.074 or start.distance_squared_to(points[i])>175.*175.:
			trace[n]=Vector4(start.x,start.y,points[i].x,points[i].y)
			n+=1
			axis=dir
			start=points[i]
		walked+=points[i].distance_to(points[j])
		i=j
	if n<CAPACITY and start.distance_squared_to(points[i])>.49:
		trace[n]=Vector4(start.x,start.y,points[i].x,points[i].y)
	if i==end and remaining<123. and leg<=.0 and not reverse:
		instruction="前方到达"
