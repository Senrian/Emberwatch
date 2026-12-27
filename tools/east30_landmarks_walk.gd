extends SceneTree

# Instantiate only collision shapes, without any world, meshes or saved game.
# Sweep an upright human capsule through every door in rotated lot frames.
const AREAS=[
	preload("res://scripts/east29_buildings.gd"),
	preload("res://scripts/east30_landmarks.gd"),
	preload("res://scripts/east30_alpine_kit.gd"),
	preload("res://scripts/east30_isle_kit.gd")]
class Yard extends Node3D:
	var k={"font":SystemFont.new(),"mats":{
		"wood":StandardMaterial3D.new(),"rust":StandardMaterial3D.new(),
		"stucco":StandardMaterial3D.new(),"wall":StandardMaterial3D.new(),"brick":StandardMaterial3D.new()}}
var lots=[]
var total=0
var failures=0
var query=PhysicsShapeQueryParameters3D.new()

func _initialize():
	run.call_deferred()

func expect(ok,name,where):
	total+=1
	if not ok:
		failures+=1
		if failures<=12:print("UNEXPECTED ",name," ",where)

func arrange(site):
	for kind in site._data().SITES:
		var spec=site.spec(kind)
		if not spec.get("open",false):continue
		var designs=spec.get("designs",3 if kind in ["home","arcade"] else 1)
		for i in designs:
			var ix=lots.size()
			var yaw=.3927*ix+.123
			var p=Vector3(3109.+93.*(ix%10),.173*ix,-511.+116.*floorf(ix/10.))
			var tr=Transform3D(Basis(Vector3.UP,yaw),p)
			var body=StaticBody3D.new()
			body.name=kind+"_"+str(i)
			body.transform=tr
			site._physical(body,kind,site._prefix(kind,i))
			site.space.add_child(body)
			lots.append([body,spec,kind])

func open(test,body,p):
	query.transform=Transform3D(Basis.IDENTITY,body.to_global(p)+Vector3.UP*.945)
	return test.intersect_shape(query,1).is_empty()

func supported(test,body,p):
	var point=body.to_global(p)
	var ray=PhysicsRayQueryParameters3D.create(point+Vector3.UP*.043,point-Vector3.UP*.314)
	return not test.intersect_ray(ray).is_empty()

func check(test,row):
	var body=row[0]
	var plan=row[1]
	var door=plan.door.z if row[2]=="home" else plan.sign.z
	var limit=plan.size.y*.5+.733
	var intervals=ceili(maxf(.0,limit-door+.656)*7.)+3
	for i in intervals:
		var z=lerpf(limit,door-.656,float(i)/float(intervals-1))
		for dx in [-.174,.0,.174]:
			var foot=Vector3(dx,.13,z)
			expect(open(test,body,foot),body.name,"door "+str(foot))
	for key in plan:
		if key in ["visitor","npc"] or key.ends_with("_spot"):
			var foot=plan[key]
			if foot==Vector3.ZERO:continue
			expect(open(test,body,foot),body.name,key+" clearance")
			expect(supported(test,body,foot),body.name,key+" footing")
	for pair in plan.get("staff",[]):
		var foot=pair[0]
		expect(open(test,body,foot),body.name,"staff")
		expect(supported(test,body,foot),body.name,"staff footing")
	if row[2]=="farol":
		for i in 72:
			var origin=Vector3(.0,plan.deck_spot.y,plan.lantern.z)
			var foot=origin+Basis(Vector3.UP,i*TAU/72.)*(plan.deck_spot-origin)
			expect(open(test,body,foot),body.name,"deck")
			expect(supported(test,body,foot),body.name,"deck footing")

func run():
	var g=Yard.new()
	root.add_child(g)
	var sites=[]
	for catalog in AREAS:
		var place=catalog.new(g,g)
		sites.append(place)
		arrange(place)
	var capsule=CapsuleShape3D.new()
	capsule.radius=.36
	capsule.height=1.84
	query.shape=capsule
	await physics_frame
	await physics_frame
	var test=g.get_world_3d().direct_space_state
	for row in lots:check(test,row)
	for site in sites:site.unload()
	await process_frame
	g.queue_free()
	await process_frame
	print("ENTRIES ",lots.size()," plots, ",total," physical checks, ",failures," errors")
	quit(1 if failures else 0)
