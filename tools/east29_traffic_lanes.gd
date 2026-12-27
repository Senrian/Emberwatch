extends SceneTree
# Static turn envelopes. Compare a stopped driver with a driver at every
# other sample of the adjacent turn, instead of hoping they arrive at the
# same instant in a traffic replay.
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Rail=preload("res://scripts/east29_traffic_taxipath.gd")
const Plan=preload("res://scripts/east29_plan.gd")
var checks=0
var failures=0
var zone=Plan.grid(3,3)

func poses(route,half,width,arc=-1.):
	var out=[]
	var at=arc if arc>=.0 else route.project(zone)
	for k in range(-140,141):
		var pose=route.sight(at+k*.219) if arc>=.0 else route.sample(at+k*.219)
		var f=Vector2.from_angle(pose.z)
		var p=Vector2(pose.x,pose.y)
		out.append({"p":p,"f":f,"half":half,"width":width})
		for a in [-1.,1.]:
			for b in [-1.,1.]:
				var q=p+f*half*a+Vector2(-f.y,f.x)*width*b
				var d=Plan.closest(Vector3(q.x,Plan.BASE,q.y))
				checks+=1
				if d>-.051:
					failures+=1
					if failures<5:print("FAIL curb ",q," ",d)
	return out

func pair(a,b):
	var d=b.p-a.p
	if d.length_squared()>121.:return INF
	var cf=absf(a.f.dot(b.f))
	var sf=absf(a.f.cross(b.f))
	var along=absf(d.dot(a.f))-a.half-b.half*cf-b.width*sf
	var across=absf(d.cross(a.f))-a.width-b.width*cf-b.half*sf
	var along_b=absf(d.dot(b.f))-b.half-a.half*cf-a.width*sf
	var across_b=absf(d.cross(b.f))-b.width-a.width*cf-a.half*sf
	return maxf(maxf(along,across),maxf(along_b,across_b))

func junction(world):
	var lanes=[]
	for v in [world.buses[0],world.patrol]:
		lanes.append(poses(v.path,v.half,v.width))
	for path in world.paths:
		if path.winding<0 and absf(path.length-world.main.length)<151.:
			lanes.append(poses(path,2.344,.927))
	if lanes.size()!=3:
		print("FAIL expected three simultaneous turns, got ",lanes.size())
		failures+=1
	compare(lanes)

func compare(lanes):
	for i in lanes.size():
		for j in range(i+1,lanes.size()):
			var best=INF
			var positions=[]
			for a in lanes[i]:
				for b in lanes[j]:
					var dist=pair(a,b)
					if dist<best:
						best=dist
						positions=[a.p-zone,b.p-zone,a.f,b.f]
					checks+=1
			print("Minimum clearance between lanes ",i," and ",j," = %.3f m"%best)
			if best<.13:
				print("FAIL conflict ",positions)
				failures+=1


func west_exit(world):
	# This pair once touched as the cab pulled away from the west
	# taxi stand alongside an inner-lane car waiting at the junction.
	zone=Plan.grid(-6,0)
	var cab=Rail.new()
	if not cab.build(Rail.DEST[7],Rail.DEST[3]) or cab.turns[0].p!=zone or cab.turns[0].turn!=1:
		print("FAIL approach configuration")
		failures+=1
		return
	var lane=world.paths[-2]
	var arc=cab.turns[0]
	var mid=(arc.at+arc.through)*.5
	print("West terminal")
	compare([poses(cab,2.344,.927,mid),poses(lane,2.344,.927)])

func _initialize():
	var world=Flow.new()
	for i in [-3,3]:
		for j in [-3,3]:
			zone=Plan.grid(i,j)
			print("Corner ",Vector2i(i,j))
			junction(world)
	west_exit(world)
	print(checks," checks ",failures," errors")
	quit(1 if failures else 0)
