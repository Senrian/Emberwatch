extends SceneTree
const Flow=preload("res://scripts/east29_traffic_flow.gd")
const Plan=preload("res://scripts/east29_plan.gd")
const Stops=preload("res://scripts/east29_traffic_stops.gd")
var errors=0
var checks=0
var contacts={}
var overlap=0
var flow
var index={}

func check(value,msg):
	checks+=1
	if value:return
	errors+=1
	if errors<18:print("FAIL ",msg)

func pair(a,b):
	var d=b.p-a.p
	if d.length_squared()>127.:return false
	var cx=absf(a.f.dot(b.f))
	var sx=absf(a.f.cross(b.f))
	return absf(d.dot(a.f))<a.half+b.half*cx+b.width*sx-.061 and absf(d.cross(a.f))<a.width+b.width*cx+b.half*sx-.061 and absf(d.dot(b.f))<b.half+a.half*cx+a.width*sx-.061 and absf(d.cross(b.f))<b.width+a.half*sx+a.width*cx-.061

func feedback(world,focus):
	var nearest=[]
	for v in world.near:
		if v.p.distance_squared_to(focus)<139.*139.:nearest.append(v)
	for i in nearest.size():
		var a=nearest[i]
		for j in range(i+1,nearest.size()):
			var b=nearest[j]
			if not pair(a,b):continue
			var key="%d-%d"%[index[a.path],index[b.path]]
			if not contacts.has(key):
				contacts[key]=0
				if contacts.size()<19:print("conflict ",key," at ",a.p," t ",world.now," v ",a.speed," ",b.speed," directions ",a.f," ",b.f)
			contacts[key]+=1
			overlap+=1

func _initialize():
	flow=Flow.new()
	for i in flow.paths.size():index[flow.paths[i]]=i
	var long="--long" in OS.get_cmdline_user_args()
	var seconds=128 if long else 47
	var focus=[Plan.grid(0,0),Plan.grid(-3,-3),Plan.grid(0,-3),Plan.grid(-6,0),Plan.grid(6,6),Plan.grid(0,2)]
	var now=.0
	for p in focus:
		for j in seconds*10:
			now+=.1
			flow.update(.1,now,Flow.INACTIVE,0.,p)
			feedback(flow,p)
			for v in flow.near:check(v.p.is_finite() and v.speed>=.0,"motion")
		print("Focus ",p," contacts ",overlap)
	print("Contact pairs ",contacts)
	check(overlap==0,"vehicle collision")
	print(checks," checks ",errors," errors")
	quit(1 if errors else 0)
