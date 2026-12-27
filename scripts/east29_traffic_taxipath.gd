extends RefCounted
# Short trips in the city grid. A stand is a centreline point (x, z) plus
# a heading index. The two sides of the same street are distinct stands.
const Walkers=preload("res://scripts/east29_traffic_walkers.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
const DIR=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
const NAMES=["金桂苑","同兴早市","东泰体育公园","滨江文化中心","澄湾广场","望湖医院","城北出口","城西出口","城东出口"]
const NOTES=["回家和补给","菜摊与鱼市","运动公园","滨水步道","商圈与停车场","医疗站","步行往 101 茶山线","步行往 102 稻乡线","步行往 103 港城线"]
const DEST=[
	Vector3(6728,1152,2),Vector3(6672,1488,1),Vector3(7295,1152,2),
	Vector3(7344,1200,3),Vector3(7288,1728,0),Vector3(6728,1728,0),
	Vector3(7008,893,3),Vector3(6367,1440,2),Vector3(7649,1440,0)]
const ORIGIN=Vector3(-9000,-9000,-1)
const PICKUP=1.234
const HALF=2.344
const STEP=1.53
const DECEL=3.85
const SIDE=.978
var points=PackedVector2Array()
var headings=PackedFloat32Array()
var distance=PackedFloat32Array()
var speed=PackedFloat32Array()
var curve=PackedFloat32Array()
var turns=[]
var length=.0
var start=ORIGIN
var end=ORIGIN
var stop_s=.0
var stop_at=ORIGIN
var next=0

static func right(d:Vector2)->Vector2:return Vector2(-d.y,d.x)
static func center(stand:Vector3)->Vector2:return Vector2(stand.x,stand.y)
static func heading(stand:Vector3)->Vector2:return DIR[int(stand.z)]
static func width(stand:Vector3)->float:
	var d=heading(stand)
	var grid=((center(stand)-Plan.CENTRE)/Plan.PITCH).round()
	return Plan.half(roundi(grid.x if d.x==.0 else grid.y))

static func on_lane(stand:Vector3)->Vector2:
	return center(stand)+right(heading(stand))*(width(stand)-PICKUP)

static func walk(stand:Vector3)->Vector2:
	return center(stand)+right(heading(stand))*(width(stand)+SIDE)

static func curb(p:Vector3,look:Vector2,claimed=false)->Vector3:
	# Do not intercept conversations, doorways, bicycle racks or bus
	# boarding. Require an intentional look at the roadway from the curb.
	if absf(p.y-Plan.BASE)>1.22:return ORIGIN
	var at=Vector2(p.x,p.z)
	if not Plan.blocks(at,10.):return ORIGIN
	var local=at-Plan.CENTRE
	var i=(local/Plan.PITCH).round().clamp(-Vector2.ONE*6.,Vector2.ONE*6.)
	var rel=local-i*Plan.PITCH
	var dx=absf(rel.x)
	var dz=absf(rel.y)
	var cross=dx<dz
	var offset=(dx-Plan.half(int(i.x))) if cross else (dz-Plan.half(int(i.y)))
	if offset<.35 or offset>2.4:return ORIGIN
	if (dz if cross else dx)<19.:return ORIGIN
	if cross and absf(local.y)>557.:return ORIGIN
	if not cross and absf(local.x)>653.:return ORIGIN
	var lane=(3 if rel.x>.0 else 1) if cross else (0 if rel.y>.0 else 2)
	var n=right(DIR[lane])
	if not claimed and n.dot(look)>-.368:return ORIGIN
	var mark=Vector3(at.x-(rel.x if cross else .0),at.y-(.0 if cross else rel.y),lane)
	if Stops.POINTS[Stops.nearest(at)].distance_squared_to(at)<10.*10.:return ORIGIN
	return mark

static func valid(stand:Vector3)->bool:
	if not stand.is_finite() or stand.z<.0 or stand.z>3. or stand.z!=floorf(stand.z):return false
	var at=center(stand)
	if not Plan.blocks(at,.01):return false
	var delta=at-Plan.CENTRE
	var rem=delta-(delta/Plan.PITCH).round()*Plan.PITCH
	return absf(rem.dot(right(heading(stand))))<.02 and absf(rem.dot(heading(stand)))>=18.91

static func estimate(a:Vector3,b:Vector3)->float:
	var delta=(center(b)-center(a)).abs()
	return delta.x+delta.y

static func next_node(stand:Vector3,ahead:bool)->Vector2i:
	var local=(center(stand)-Plan.CENTRE)/Plan.PITCH
	return Vector2i((local+heading(stand)*(.5 if ahead else -.5)).round())

static func _priority(p:Vector2i,goal:Vector2i)->float:
	return Vector2((p-goal).abs()).dot(Plan.PITCH)

# A state also records the incoming direction. No U-turns in
# junctions, and a change of direction has a modest time cost. A Manhattan
# estimate is a lower bound for this cardinal road grid.
static func corners(a:Vector3,b:Vector3)->Array:
	var initial=next_node(a,true)
	var goal=next_node(b,false)
	var source=Vector3i(initial.x,initial.y,int(a.z))
	var open=[source]
	var parent={}
	var costs={source:.0}
	var priorities={source:_priority(initial,goal)}
	var finished=INF
	var last
	while not open.is_empty():
		var index=0
		var best=priorities[open[0]]
		for j in range(1,open.size()):
			var score=priorities[open[j]]
			if score<best:
				index=j
				best=score
		if best>=finished:break
		var key:Vector3i=open.pop_at(index)
		var here=Vector2i(key.x,key.y)
		for turn in [0,1,-1]:
			var h=posmod(key.z+turn,4)
			var other=here+Vector2i(DIR[h])
			if absi(other.x)>6 or absi(other.y)>6:continue
			var cost=costs[key]+(.0 if turn==0 else (11. if turn>0 else 21.))
			if here==goal and h==int(b.z) and cost<finished:
				finished=cost
				last=key
			var node=Vector3i(other.x,other.y,h)
			var main=Plan.boulevard(here.x if h%2 else here.y)
			cost+=(Plan.PITCH.y if h%2 else Plan.PITCH.x)*(1. if main else 1.09)
			if costs.get(node,INF)<=cost:continue
			costs[node]=cost
			priorities[node]=cost+_priority(other,goal)
			parent[node]=key
			if node not in open:open.append(node)
	var result=[]
	while last!=null:
		result.push_front(last)
		last=parent.get(last)
	return result

func _append(p:Vector2,v:float):
	if not points.is_empty():
		var span=points[-1].distance_to(p)
		if span<.004:
			speed[-1]=minf(speed[-1],v)
			return
		length+=span
	points.append(p)
	distance.append(length)
	speed.append(v)

func _straight(a:Vector2,b:Vector2,d:Vector2,w:float):
	var n=right(d)
	var from=a.dot(n)
	var to=b.dot(n)
	var run=(b-a).dot(d)
	var shift=.0
	if d.x==.0:shift=Plan.CENTRE.x*n.x
	else:shift=Plan.CENTRE.y*n.y
	var pitch=Plan.PITCH.x if d.x==.0 else Plan.PITCH.y
	var fixed=shift+roundf((from-shift)/pitch)*pitch+(5.25 if w>5. else 2.)
	var taper=minf(run*.468,23.4 if w>5. else 14.3)
	var count=maxi(1,ceili(run/STEP))
	for j in count:
		var s=run*float(j)/count
		var side=lerpf(from,fixed,smoothstep(.0,taper,s))
		side=lerpf(side,to,smoothstep(run-taper,run,s))
		if run<taper*2.+4.:
			# Use a single easing for short curb-to-corner changes.
			side=lerpf(from,to,smoothstep(.0,run,s))
		_append(a+d*s+n*(side-from),13.6 if w>5. else 9.32)
	_append(b,13.6 if w>5. else 9.32)

func _link(p:Vector2,cross:Vector2,i:int,h:int,main:bool):
	var incoming:Vector2=DIR[i]
	var outgoing:Vector2=DIR[h]
	var a=right(incoming)
	var b=right(outgoing)
	var street=((cross-Plan.CENTRE)/Plan.PITCH).round()
	var wide=Plan.half(roundi(street.x if i%2 else street.y))
	var other=Plan.half(roundi(street.y if i%2 else street.x))
	var spin=incoming.cross(outgoing)
	var anchor=cross+a*(5.25 if wide>5. else 2.)
	var turn_r=.0
	if spin!=.0:
		var near=wide>5.
		var far=other>5.
		var right_side=spin>.0
		# Keep the rear overhang clear of a stopped inner-lane vehicle
		# as the front axle enters a right turn on a broad boulevard.
		var curb=3.868 if near and far else 2.876
		var r0=(curb if near else 1.235) if right_side else (1.75 if near else 2.)
		var r1=(curb if far else 1.235) if right_side else (1.75 if far else 2.)
		turn_r=5.397 if right_side else 7.81
		if not near or not far:turn_r-=1.234
		anchor=cross+a*r0+b*r1-incoming*turn_r
	_straight(p,anchor,incoming,wide)
	var stop=length-(anchor-cross).dot(incoming)-other-HALF-(Walkers.STOP+Walkers.LEAD if main else 1.04)
	var entry=length
	if spin!=.0:
		var pivot=anchor+outgoing*turn_r
		var count=ceili(turn_r*4.2)
		for j in count+1:
			var angle=spin*PI*.5*j/float(count)
			var q=pivot+(anchor-pivot).rotated(angle)
			_append(q,sqrt(turn_r*3.537))
	turns.append({"at":entry,"stop":minf(stop,entry-HALF),"through":length,"north":i%2==1,"light":main,"turn":signi(roundi(spin)),"p":cross,"dir":i})
	return points[-1]

func build(a:Vector3,b:Vector3)->bool:
	if not valid(a) or not valid(b) or estimate(a,b)<1.:return false
	start=a
	end=b
	stop_at=b
	points.clear()
	headings.clear()
	distance.clear()
	curve.clear()
	speed.clear()
	turns.clear()
	length=.0
	next=0
	var p=on_lane(a)
	var d=heading(a)
	var target=on_lane(b)
	var same=a.z==b.z and absf(d.cross(center(b)-center(a)))<.01 and (target-p).dot(d)>.0 and next_node(a,true)==next_node(b,true)
	if not same:
		var nodes=corners(a,b)
		if nodes.is_empty():return false
		for j in nodes.size():
			var key=nodes[j]
			var out=nodes[j+1].z if j+1<nodes.size() else int(b.z)
			p=_link(p,Plan.grid(key.x,key.y),key.z,out,Plan.boulevard(key.x) and Plan.boulevard(key.y))
	_straight(p,target,heading(b),width(b))
	if points.size()<2:return false
	speed[-1]=.0
	stop_s=length
	headings.resize(points.size())
	curve.resize(points.size())
	for j in range(points.size()-1,-1,-1):
		var incoming=points[maxi(0,j-1)].direction_to(points[j])
		var outgoing=points[j].direction_to(points[mini(points.size()-1,j+1)])
		if j==0:incoming=outgoing
		if j==points.size()-1:outgoing=incoming
		headings[j]=(incoming+outgoing).angle()
		var span=distance[mini(points.size()-1,j+1)]-distance[maxi(0,j-1)]
		curve[j]=incoming.angle_to(outgoing)*2./maxf(.074,span)
		if absf(curve[j])>.024:speed[j]=minf(speed[j],sqrt(3.96/absf(curve[j])))
		if j>0:speed[j-1]=minf(speed[j-1],sqrt(speed[j]*speed[j]+2.*DECEL*(distance[j]-distance[j-1])))
	return true

func sample(v):
	var to=clampi(distance.bsearch(v.s),1,points.size()-1)
	var from=to-1
	var t=clampf((v.s-distance[from])/(distance[to]-distance[from]),.0,1.)
	v.p=points[from].lerp(points[to],t)
	v.heading=lerp_angle(headings[from],headings[to],t)
	v.f=Vector2.from_angle(v.heading)
	v.turn=clampf(atan(v.axle*lerpf(curve[from],curve[to],t)),-.593,.593)
	v.ceiling=lerpf(speed[from],speed[to],t)
	if to==distance.size()-1:v.ceiling=maxf(v.ceiling,.46)
	while next<turns.size() and turns[next].through+3.62<v.s:next+=1

func bend_gap(s):
	if next>=turns.size():return INF
	return maxf(.0,turns[next].at-s)

func sight(s):
	var q=clampf(s,.0,length)
	var to=clampi(distance.bsearch(q),1,points.size()-1)
	var from=to-1
	var t=clampf((q-distance[from])/(distance[to]-distance[from]),.0,1.)
	var p=points[from].lerp(points[to],t)
	return Vector4(p.x,p.y,lerp_angle(headings[from],headings[to],t),.0)

func signal_gap(v,clock:float)->float:
	if next>=turns.size():return INF
	var junction=turns[next]
	if not junction.light:return INF
	var ahead=junction.stop-v.s
	if ahead<-.014 or ahead>57.:return INF
	var hue=Plan.lamp_state(clock,junction.north)
	if hue==0 or (hue==1 and ahead>v.speed*v.speed/(2.*DECEL)+.47):return maxf(.0,ahead)
	return INF

func early(s:float)->float:
	var first=clampi(distance.bsearch(s+14.),1,points.size()-1)
	for j in range(first,points.size()-1,2):
		if absf(curve[j])>.007:continue
		var dir=Vector2.from_angle(headings[j])
		var n=right(dir)
		var grid=((points[j]-Plan.CENTRE)/Plan.PITCH).round()
		var w=Plan.half(roundi(grid.x if absf(dir.x)<.5 else grid.y))
		var point=points[j]+n*(2. if w<5. else 2.71)
		var near=curb(Vector3(point.x,Plan.BASE,point.y),-n,true)
		if near==ORIGIN:continue
		stop_at=near
		stop_s=distance[j]
		return stop_s
	return length
