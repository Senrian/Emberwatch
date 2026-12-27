extends RefCounted
# Arc-length parameterisation in map metres. A route is a closed centreline.
# X is east, map Y is world Z. Turning right rotates towards positive map Y.
const Walkers=preload("res://scripts/east29_traffic_walkers.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
var points := PackedVector2Array()
var distances := PackedFloat32Array()
var angles := PackedFloat32Array()
var curve := PackedFloat32Array()
var signals=[]
var platforms=[]
var crossings=[]
var bends=[]
var length=.0
var winding=1
var express=false
var transit=false
var shared=false
var limit=13.89

func record():
	return {"points":points,"distances":distances,"angles":angles,"curve":curve,
		"signals":signals,"platforms":platforms,"crossings":crossings,"bends":bends,
		"length":length,"winding":winding,"express":express,"transit":transit,"limit":limit}

func _init(bounds:Rect2i,clockwise=true,inner=false,bus=false,baked=null):
	if baked:
		points=baked.points
		distances=baked.distances
		angles=baked.angles
		curve=baked.curve
		signals=baked.signals.duplicate(true)
		platforms=baked.platforms
		crossings=baked.crossings
		bends=baked.bends
		length=baked.length
		winding=baked.winding
		express=baked.express
		transit=baked.transit
		limit=baked.limit
		stop_lines()
		return
	express=inner
	transit=bus
	winding=1 if clockwise else -1
	shared=bounds==Rect2i(-3,-3,6,6)
	var x=bounds.position.x
	var y=bounds.position.y
	var x1=bounds.end.x
	var y1=bounds.end.y
	var corners=[Vector2i(x,y),Vector2i(x1,y),Vector2i(x1,y1),Vector2i(x,y1)]
	if not clockwise:corners=[corners[0],corners[3],corners[2],corners[1]]
	var arcs=[]
	var major=true
	for j in 4:
		var c=corners[j]
		var prev=corners[posmod(j-1,4)]
		var next=corners[(j+1)%4]
		var incoming=Vector2(c-prev).normalized()
		var outgoing=Vector2(next-c).normalized()
		var x_main=Plan.boulevard(c.x)
		var y_main=Plan.boulevard(c.y)
		major=major and x_main and y_main
		var incoming_main=x_main if incoming.y!=.0 else y_main
		var outgoing_main=x_main if outgoing.y!=.0 else y_main
		var left=winding<0
		# Downtown has a long outer-lane coach, a patrol car inside it
		# and oncoming left-turn traffic. The three swept rectangles
		# need distinct radii and transitions even if one driver stops.
		var r=(9.005 if express else 6.48) if x_main and y_main else 4.48
		if shared:r=6.59 if bus else (10.08 if express else 13.315)
		elif left:r+=4.31 if x_main and y_main else 2.32
		var at=Plan.grid(c.x,c.y)
		var corner=at+right(incoming)*narrow(incoming_main)+right(outgoing)*narrow(outgoing_main)
		var start=corner-incoming*r
		var finish=corner+outgoing*r
		arcs.append({"point":at,"a":start,"b":finish,"r":r,"dir":outgoing,
			"north":outgoing.y!=.0,"main":outgoing_main,"light":x_main and y_main})
	limit=(15.62 if inner else 13.89) if major else 9.72
	for j in 4:
		var before=arcs[j]
		var after=arcs[(j+1)%4]
		straight(before,after)
		bends.append(length)
		var centre=after.a+after.dir*after.r
		var start=after.a-centre
		var segments=ceili(after.r*3.87)
		for i in range(1,segments+1):
			emit(centre+start.rotated(winding*.5*PI*i/segments))
	finalize()
	if transit:
		for id in Stops.POINTS.size():
			var p=Stops.POINTS[id]
			# The front entrance, not the vehicle centre, meets the post.
			platforms.append(project(p)-3.914)
	for point in crossings:
		if not point.controlled:continue
		var threshold=project(point.p)
		signals.append({"s":wrapf(threshold,.0,length),"north":point.north})
	stop_lines()

func stop_lines():
	# Keep the route sample offsets while correcting stop bars. The ground
	# paint reserves the entire 3.9 metre crosswalk and a stop bar beyond
	# it. Older survey bundles put their thresholds at the near kerb.
	for marker in signals:
		var state=sample(marker.s)
		var p=Vector2(state.x,state.y)
		var f=Vector2.from_angle(state.z)
		var dir=Vector2(.0,signf(f.y)) if marker.north else Vector2(signf(f.x),.0)
		var node=Plan.CENTRE+((p-Plan.CENTRE)/Plan.PITCH).round()*Plan.PITCH
		var shift=maxf(.0,Walkers.MARGIN-(node-p).dot(dir))
		marker.s=wrapf(marker.s-shift*1.012,.0,length)
	signals.sort_custom(func(a,b):return a.s<b.s)

func right(direction):
	return Vector2(-direction.y,direction.x)

func lane(main):
	if not main:return 2.
	return 1.75 if express else 5.25

func narrow(main):
	# The rear wheels track inside a turn. Ease out of the curb lane before
	# a tight right turn, allowing for the bus width and rear overhang.
	if shared:return 3.95 if transit else (-.076 if express else 2.844)
	if winding<0:return 1.75 if main else 2.
	if not main:return 1.26
	if transit:return 2.927
	return .762 if express else 3.287

func straight(a,b):
	var d=a.dir
	var r=right(d)
	var span=(b.a-a.b).dot(d)
	var steps=ceili(span/1.49)
	var start=a.b.dot(r)
	var target=a.point.dot(r)+lane(a.main)
	var end=b.a.dot(r)
	var taper=minf(span*.38,24.6 if a.main else 13.6)
	for i in steps+1:
		if i==0 and not points.is_empty():continue
		var u=i/float(steps)
		var depth=span*u
		var shift=lerpf(start,target,smoothstep(.0,taper,depth))
		shift=lerpf(shift,end,smoothstep(span-taper,span,depth))
		emit(a.b+d*depth+r*(shift-start))
	# The junction reference is near the edge. stop_lines() offsets it
	# to the actual painted bar after the whole route is built. Corner
	# lights hold traffic before the arc begins, keeping the turn clear.
	var gap=Plan.PITCH.y if a.north else Plan.PITCH.x
	var n=roundi(a.point.distance_to(b.point)/gap)
	for j in range(1,n):
		var q=a.point+d*gap*j
		var lattice=Vector2i(((q-Plan.CENTRE)/Plan.PITCH).round())
		var controlled=Plan.boulevard(lattice.x) and Plan.boulevard(lattice.y)
		crossings.append({"p":q-d*(Plan.MAIN_HALF+.96),"north":a.north,"controlled":controlled})
	if b.light:
		var stop=b.a-d*.653
		var at=b.point-d*(Plan.MAIN_HALF+.96)
		if at.dot(d)<stop.dot(d):stop=at
		crossings.append({"p":stop,"north":a.north,"controlled":true})

func emit(p):
	if not points.is_empty():
		var gap=points[-1].distance_to(p)
		if gap<.001:return
		length+=gap
	points.append(p)
	distances.append(length)

func finalize():
	var n=points.size()-1
	points[n]=points[0]
	for i in n:
		var before=points[i]-points[posmod(i-1,n)]
		var after=points[i+1]-points[i]
		var tangent=(before.normalized()+after.normalized()).normalized()
		angles.append(tangent.angle())
		curve.append(before.angle_to(after)*2./maxf(.001,before.length()+after.length()))
	angles.append(angles[0])
	curve.append(curve[0])

func project(p):
	var best=INF
	var s=.0
	for j in points.size()-1:
		var a=points[j]
		var d=points[j+1]-a
		var u=clampf((p-a).dot(d)/d.length_squared(),.0,1.)
		var gap=p.distance_squared_to(a+d*u)
		if gap<best:
			s=distances[j]+u*(distances[j+1]-distances[j])
			best=gap
	return s

# One binary search serves position, yaw and steering curvature.
func sample(s:float)->Vector4:
	s=wrapf(s,.0,length)
	var b=clampi(distances.bsearch(s),1,points.size()-1)
	var a=b-1
	var u=clampf((s-distances[a])/(distances[b]-distances[a]),.0,1.)
	var p=points[a].lerp(points[b],u)
	return Vector4(p.x,p.y,lerp_angle(angles[a],angles[b],u),lerpf(curve[a],curve[b],u))

# The original 2.9 outer ring has the same stops but slightly wider
# corner radii. Preserve the stage and the fraction already travelled
# on that stage. Docked buses must remain aligned with their post.
const PRIOR_STOPS=[40.780210,376.780214,600.780214,695.534425,983.534425,1175.534486,
	1270.288148,1494.288148,1830.288148,1925.042421,2117.042386,2405.042299]
const PRIOR_LENGTH=2459.015952
func chainage(saved):
	if saved.has("stages") or not transit:return saved.s
	var id=posmod(int(saved.get("station",next_station(saved.s))),platforms.size())
	if float(saved.get("wait",.0))>.0:return platforms[id]
	var old_leg=fposmod(PRIOR_STOPS[id]-PRIOR_STOPS[id-1],PRIOR_LENGTH)
	var leg=fposmod(platforms[id]-platforms[id-1],length)
	var left=fposmod(PRIOR_STOPS[id]-saved.s,PRIOR_LENGTH)
	return fposmod(platforms[id]-leg*clampf(left/old_leg,.0,1.),length)

func next_station(s):
	var index=platforms.bsearch(s)
	return 0 if index>=platforms.size() else index

func next_signal(s:float):
	if signals.is_empty():return null
	for node in signals:
		if node.s>=s:return node
	return signals.front()

func bend_gap(s:float)->float:
	var i=bends.bsearch(s)
	var ahead=bends[i] if i<bends.size() else bends[0]+length
	return ahead-s
