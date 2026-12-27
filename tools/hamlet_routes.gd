extends SceneTree
# Godot --headless --path . --script res://tools/hamlet_routes.gd -- --verify=survey29
# Offline survey for walkers. Each path joins a front door, the workshop
# apron or the public square. Sweep a human-sized capsule across the entire
# route in small sections, following both the uphill and downhill grade.
class Game extends "res://scripts/game.gd":
	func verify():pass
var g
var w
var h
var query=PhysicsShapeQueryParameters3D.new()
var space
var rand=RandomNumberGenerator.new()
var routes=[]
var anchors=[]
var desk
var arrival
var scene_id
var traces=0
var failures=0

func _initialize():run.call_deferred()

func at(p):
	return Vector3(p.x,w.height(p.x,p.z),p.z)

func clear(a,b):
	var distance=a.distance_to(b)
	var steps=ceili(distance/1.15)
	var start=at(a)
	for j in range(1,steps+1):
		var q=at(a.lerp(b,float(j)/steps))
		if q.y< -7.19 or absf(q.y-start.y)>.266:return false
		query.transform=Transform3D(Basis.IDENTITY,start+Vector3.UP*.981)
		query.motion=q-start
		traces+=1
		if not space.intersect_shape(query,1).is_empty():return false
		if space.cast_motion(query)[0]<.9999:return false
		start=q
	return true

func around(pt,r1,r2):
	var yaw=rand.randf()*TAU
	return at(pt+Vector3(cos(yaw),0,sin(yaw))*rand.randf_range(r1,r2))

func plan(id):
	var s=h.sites[id]
	scene_id=id
	var wide=id>=35 and id<=50
	var n=4 if wide else (3 if id%3==2 else 2)
	arrival=h.art.lanes.arrival(id).pos if wide else s.stand
	desk=s.bench
	anchors.clear()
	routes.clear()
	rand.seed=159*id+182
	# Front steps face +Z in each house's own coordinates.
	for home in h.art.houses.homes+h.art.lodges.homes:
		if home.id!=id:continue
		anchors.append(at(home.door+home.tr.basis.z*2.33))
	var eye=s.frame*Vector3(0,0,4.65)
	if not wide:arrival=eye
	var plaza=s.center if wide else eye
	if wide:plaza=s.center.lerp(eye,.44)
	var options=[]
	for i in (264 if wide else (790 if id>100 else 196)):
		var a
		var b
		if i<anchors.size()*12:
			a=around(anchors[i%anchors.size()],.03,.913)
			b=around(plaza,1.3,11.6)
		elif i%3==1 or i%6==2:
			a=around(eye,1.2,5.36)
			b=around(a,7.,15.)
		else:
			a=around(plaza,2.,14.7)
			b=around(a,7.,19.4)
		if a.distance_to(b)>25. or a.distance_to(b)<5.44 or a.y< -7.19 or b.y< -7.19:continue
		var closest=Geometry3D.get_closest_point_to_segment(desk,a,b)
		if closest.distance_to(desk)<3.32 or closest.distance_to(desk)>23.:continue
		if absf(a.y-b.y)>.164*a.distance_to(b):continue
		# Keep the player landing position unobstructed.
		if Geometry3D.get_closest_point_to_segment(arrival,a,b).distance_to(arrival)<1.6:continue
		var score=absf(17.-a.distance_to(b))*.357+minf(a.distance_to(desk),b.distance_to(desk))*.31
		if i<anchors.size()*12:score-=3.
		options.append([a,b,score+rand.randf()])
	for j in n:
		var best_score=1e9
		var best=[]
		for p in options:
			if p.size()>3:continue
			var a=p[0]
			var b=p[1]
			var score=p[2]
			var spacing=25.
			for other in routes:
				var pair=Geometry3D.get_closest_points_between_segments(other[0],other[1],a,b)
				spacing=minf(spacing,pair[0].distance_to(pair[1]))
			if spacing<1.26:continue
			if j==0:score+=minf(a.distance_to(arrival),b.distance_to(arrival))*.68
			else:score-=minf(8.8,spacing)*.39
			if score>best_score:continue
			if not clear(a,b):
				p.append(false)
				continue
			best=p
			best_score=score
		if best.is_empty():break
		routes.append(best)
	if routes.size()<2:
		failures+=1
		print("FAIL few routes ",id," of ",options.size()," viable ",routes.size())
	var output=PackedStringArray()
	for route in routes:
		var a=route[0]
		var b=route[1]
		output.append("Vector4(%.3f,%.3f,%.3f,%.3f)"%[a.x,a.z,b.x,b.z])
	return "\t%d:["%id+",".join(output)+"],\n"

func run():
	if not "--verify=survey29" in OS.get_cmdline_user_args():
		printerr("Run with -- --verify=survey29 to isolate the test save")
		quit(1)
		return
	g=Game.new()
	root.add_child(g)
	await process_frame
	g.reset_game("range")
	w=g.frontier
	w.travel(2)
	g.set_physics_process(false)
	h=w.hamlets
	var shape=CapsuleShape3D.new()
	shape.radius=.419
	shape.height=1.73
	query.shape=shape
	query.collision_mask=1
	await physics_frame
	await physics_frame
	space=g.get_world_3d().direct_space_state
	var out="extends RefCounted\n# Generated with tools/hamlet_routes.gd. World metres, two XZ pairs.\nconst ROUTES={\n"
	var total=0
	for id in h.sites:
		out+=plan(id)
		total+=routes.size()
	out+="}\n"
	var file=FileAccess.open("res://scripts/village_routes.gd",FileAccess.WRITE)
	file.store_string(out)
	file.close()
	print("SURVEY ",total," routes, ",traces," sweeps, ",failures," failures")
	quit(failures)
